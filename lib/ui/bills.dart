import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/models.dart';

/// Bill analyzer: manual entry, meter readings, and on-device OCR (ML Kit,
/// free) with a mandatory review step — OCR values are never trusted blindly.
class BillsPage extends StatelessWidget {
  const BillsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final bills = store.bills.reversed.toList();
    final readings = store.readings.reversed.toList();
    return Scaffold(
      appBar: AppBar(title: Text(S.t('bills'))),
      floatingActionButton: Column(mainAxisSize: MainAxisSize.min, children: [
        FloatingActionButton.small(
          heroTag: 'reading',
          onPressed: () => showModalBottomSheet(
              context: context, isScrollControlled: true,
              builder: (_) => const ReadingEditor()),
          child: const Icon(Icons.speed),
        ),
        const SizedBox(height: 8),
        FloatingActionButton.extended(
          heroTag: 'bill',
          onPressed: () => showModalBottomSheet(
              context: context, isScrollControlled: true,
              builder: (_) => const BillEditor()),
          icon: const Icon(Icons.add),
          label: Text(S.t('add_bill')),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.document_scanner_outlined),
          label: Text(S.t('bill_ocr')),
          onPressed: () async {
            final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
            if (picked == null || !context.mounted) return;
            showModalBottomSheet(context: context, isScrollControlled: true,
                builder: (_) => BillEditor(ocrPath: picked.path));
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(S.t('bill_ocr_note'), style: const TextStyle(fontSize: 11, color: WColors.gray, height: 1.4)),
        ),
        if (bills.isEmpty) Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(S.t('no_bills'), textAlign: TextAlign.center),
        )),
        if (bills.length >= 2) ...[
          Builder(builder: (_) {
            final last = bills[0], prev = bills[1];
            final dK = last.kwh - prev.kwh, dA = last.amount - prev.amount;
            return Card(child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(S.t('bill_compare'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  SourceChip(S.t('src_bill'), WColors.energyGreen),
                ]),
                const SizedBox(height: 8),
                Text('${S.t('bill_kwh')}: ${dK >= 0 ? '+' : ''}${dK.toStringAsFixed(0)}'),
                Text('${S.t('bill_amount')}: ${dA >= 0 ? '+' : ''}${dA.toStringAsFixed(0)} ${last.currency}'),
              ]),
            ));
          }),
        ],
        Text(S.t('bill_history'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        for (final b in bills)
          Card(child: ListTile(
            leading: Icon(b.source == 'ocr' ? Icons.document_scanner : Icons.edit_note,
                color: WColors.energyGreen),
            title: Text('${b.kwh.toStringAsFixed(0)} ${S.t('kwh')} — ${b.amount.toStringAsFixed(0)} ${b.currency}'),
            subtitle: Text('${b.periodStart.toIso8601String().substring(0, 10)} → ${b.periodEnd.toIso8601String().substring(0, 10)}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => store.deleteBill(b.id),
            ),
            onTap: () => showModalBottomSheet(context: context, isScrollControlled: true,
                builder: (_) => BillEditor(existing: b)),
          )),
        const SizedBox(height: 14),
        Text(S.t('readings'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        if (readings.isEmpty) Text(S.t('empty'), style: const TextStyle(color: WColors.gray)),
        for (final r in readings)
          Card(child: ListTile(
            leading: const Icon(Icons.electric_meter, color: WColors.cyan),
            title: Text('${r.value.toStringAsFixed(1)} ${S.t('kwh')}'),
            subtitle: Text(r.date.toIso8601String().substring(0, 10)),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => store.deleteReading(r.id),
            ),
          )),
        const SizedBox(height: 90),
      ]),
    );
  }
}

/// Extracts numbers from OCR text without guessing: finds numbers near
/// kWh/amount keywords, otherwise surfaces the biggest numbers for review.
Map<String, double?> parseBillText(String text) {
  double? kwh, amount, prev, curr;
  final lines = text.split('\n');
  final numRe = RegExp(r'(\d[\d,]*\.?\d*)');
  double? firstNum(String s) {
    final m = numRe.firstMatch(s.replaceAll(',', ''));
    return m == null ? null : double.tryParse(m.group(1)!);
  }
  for (final l in lines) {
    final low = l.toLowerCase();
    if (kwh == null && (low.contains('kwh') || l.contains('ك.و') || l.contains('كيلووات'))) {
      kwh = firstNum(low.replaceAll('kwh', ' '));
    }
    if (amount == null && (low.contains('total') || low.contains('amount') || l.contains('إجمالي') || l.contains('المبلغ'))) {
      final nums = numRe.allMatches(l.replaceAll(',', '')).toList();
      if (nums.isNotEmpty) amount = double.tryParse(nums.last.group(1)!);
    }
    if (prev == null && (low.contains('previous') || l.contains('سابق'))) prev = firstNum(l);
    if (curr == null && (low.contains('current') || l.contains('حالي'))) curr = firstNum(l);
  }
  return {'kwh': kwh, 'amount': amount, 'prev': prev, 'curr': curr};
}

class BillEditor extends StatefulWidget {
  final Bill? existing;
  final String? ocrPath;
  const BillEditor({super.key, this.existing, this.ocrPath});
  @override
  State<BillEditor> createState() => _BillEditorState();
}

class _BillEditorState extends State<BillEditor> {
  final _form = GlobalKey<FormState>();
  late DateTime _start, _end;
  double _prev = 0, _curr = 0, _kwh = 0, _amount = 0;
  String _source = 'manual';
  bool _scanning = false;
  String? _ocrNote;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final now = DateTime.now();
    _start = e?.periodStart ?? DateTime(now.year, now.month - 1, now.day);
    _end = e?.periodEnd ?? now;
    if (e != null) {
      _prev = e.prevReading; _curr = e.currReading; _kwh = e.kwh;
      _amount = e.amount; _source = e.source;
    }
    if (widget.ocrPath != null) _scan(widget.ocrPath!);
  }

  Future<void> _scan(String path) async {
    setState(() { _scanning = true; _ocrNote = null; });
    try {
      final rec = TextRecognizer();
      final res = await rec.processImage(InputImage.fromFilePath(path));
      await rec.close();
      final found = parseBillText(res.text);
      setState(() {
        _source = 'ocr';
        if (found['kwh'] != null) _kwh = found['kwh']!;
        if (found['amount'] != null) _amount = found['amount']!;
        if (found['prev'] != null) _prev = found['prev']!;
        if (found['curr'] != null) _curr = found['curr']!;
        _ocrNote = res.text.trim().isEmpty ? S.t('ocr_none') : S.t('ocr_review');
      });
    } catch (_) {
      setState(() => _ocrNote = S.t('ocr_none'));
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 18, right: 18, top: 18),
      child: Form(
        key: _form,
        child: ListView(shrinkWrap: true, children: [
          Text(widget.existing == null ? S.t('add_bill') : S.t('edit'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          if (_scanning) const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          ),
          if (_ocrNote != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_ocrNote!, style: const TextStyle(color: WColors.warn, fontSize: 12)),
            ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _dateField(true)),
            const SizedBox(width: 8),
            Expanded(child: _dateField(false)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _num('bill_prev', _prev, (v) => _prev = v)),
            const SizedBox(width: 8),
            Expanded(child: _num('bill_curr', _curr, (v) => _curr = v)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _num('bill_kwh', _kwh, (v) => _kwh = v, required: true)),
            const SizedBox(width: 8),
            Expanded(child: _num('bill_amount', _amount, (v) => _amount = v, required: true)),
          ]),
          if (_curr > _prev)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Δ ${_curr - _prev} = ${(_curr - _prev).toStringAsFixed(1)} ${S.t('kwh')}',
                  style: const TextStyle(fontSize: 12, color: WColors.gray)),
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              _form.currentState!.save();
              final store = context.read<Store>();
              store.putBill(Bill(
                id: widget.existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                periodStart: _start, periodEnd: _end,
                prevReading: _prev, currReading: _curr,
                kwh: _kwh, amount: _amount,
                currency: store.currency, source: _source,
              ));
              Navigator.pop(context);
            },
            child: Text(S.t('save')),
          ),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  Widget _dateField(bool start) {
    final d = start ? _start : _end;
    return OutlinedButton(
      onPressed: () async {
        final picked = await showDatePicker(
          context: context, initialDate: d,
          firstDate: DateTime(2020), lastDate: DateTime(2100),
        );
        if (picked != null) setState(() => start ? _start = picked : _end = picked);
      },
      child: Text('${start ? S.t('from') : S.t('to')}: ${d.toIso8601String().substring(0, 10)}',
          style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _num(String label, double init, void Function(double) set, {bool required = false}) {
    return TextFormField(
      key: ValueKey('$label-$init'),
      initialValue: init == 0 ? '' : init.toStringAsFixed(1),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: S.t(label)),
      validator: (v) {
        if (!required && (v == null || v.isEmpty)) return null;
        final d = double.tryParse(v ?? '');
        if (d == null || d < 0) return S.t('invalid_number');
        return null;
      },
      onSaved: (v) => set(v == null || v.isEmpty ? 0 : double.parse(v)),
    );
  }
}

class ReadingEditor extends StatefulWidget {
  const ReadingEditor({super.key});
  @override
  State<ReadingEditor> createState() => _ReadingEditorState();
}

class _ReadingEditorState extends State<ReadingEditor> {
  final _form = GlobalKey<FormState>();
  double _value = 0;
  DateTime _date = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 18, right: 18, top: 18),
      child: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(S.t('add_reading'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          TextFormField(
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: S.t('reading_value')),
            validator: (v) {
              final d = double.tryParse(v ?? '');
              return (d == null || d < 0) ? S.t('invalid_number') : null;
            },
            onSaved: (v) => _value = double.parse(v!),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () async {
              final p = await showDatePicker(context: context, initialDate: _date,
                  firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (p != null) setState(() => _date = p);
            },
            child: Text('${S.t('reading_date')}: ${_date.toIso8601String().substring(0, 10)}'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              _form.currentState!.save();
              context.read<Store>().putReading(Reading(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                date: _date, value: _value,
              ));
              Navigator.pop(context);
            },
            child: Text(S.t('save')),
          ),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }
}
