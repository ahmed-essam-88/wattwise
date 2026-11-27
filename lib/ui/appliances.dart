import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/calc.dart';
import '../core/models.dart';

/// Typical ranges from public references (energy.gov, label datasheets).
/// They are starting estimates only; the UI forces an edit prompt.
const kLibrary = <String, List<double>>{
  // category: [typical low watts, typical high watts, typical hours/day]
  'cat_ac': [900, 3500, 6], 'cat_fridge': [100, 250, 24], 'cat_freezer': [150, 350, 24],
  'cat_tv': [50, 200, 4], 'cat_washer': [400, 1300, 1], 'cat_dryer': [1800, 5000, 1],
  'cat_fan': [30, 75, 8], 'cat_light': [5, 60, 5], 'cat_computer': [200, 500, 4],
  'cat_laptop': [30, 65, 5], 'cat_heater': [1200, 4500, 2], 'cat_dishwasher': [1200, 2400, 1],
  'cat_microwave': [600, 1200, 0.3], 'cat_oven': [1000, 3000, 1], 'cat_other': [50, 500, 2],
};

class AppliancesPage extends StatelessWidget {
  const AppliancesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final items = store.appliances;
    final grouped = <String, List<Appliance>>{};
    for (final a in items) {
      grouped.putIfAbsent(a.room.isEmpty ? '-' : a.room, () => []).add(a);
    }
    return Scaffold(
      appBar: AppBar(title: Text(S.t('nav_devices'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet(
          context: context, isScrollControlled: true,
          builder: (_) => const ApplianceEditor(),
        ),
        icon: const Icon(Icons.add),
        label: Text(S.t('add_appliance')),
      ),
      body: items.isEmpty
          ? Center(child: Text(S.t('empty')))
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                for (final room in grouped.keys) ...[
                  if (grouped.length > 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(room == '-' ? S.t('cat_other') : room,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: WColors.gray)),
                    ),
                  for (final a in grouped[room]!)
                    Card(child: ListTile(
                      leading: Switch(
                        value: a.active,
                        onChanged: (v) { a.active = v; store.putAppliance(a); },
                      ),
                      title: Text('${a.name}${a.qty > 1 ? ' x${a.qty}' : ''}'),
                      subtitle: Text(
                          '${S.t(a.category)} • ${a.watts.toStringAsFixed(0)}W • ${Calc.kwhPerMonth(a).toStringAsFixed(1)} ${S.t('kwh')}${S.t('per_month')} (${a.source == 'library' ? S.t('est_label') : S.t('src_measured')})'),
                      onTap: () => showModalBottomSheet(
                        context: context, isScrollControlled: true,
                        builder: (_) => ApplianceEditor(existing: a),
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'del') {
                            final yes = await _confirm(context);
                            if (yes) store.deleteAppliance(a.id);
                          } else if (v == 'dup') {
                            final c = Appliance.fromMap(a.toMap())
                              ..id = DateTime.now().millisecondsSinceEpoch.toString()
                              ..name = '${a.name} 2';
                            store.putAppliance(c);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'dup', child: Text(S.t('duplicate'))),
                          PopupMenuItem(value: 'del', child: Text(S.t('delete'))),
                        ],
                      ),
                    )),
                ],
                const SizedBox(height: 80),
              ],
            ),
    );
  }

  Future<bool> _confirm(BuildContext context) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(S.t('confirm_delete')),
        content: Text(S.t('cannot_undo')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(S.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(S.t('delete'))),
        ],
      ),
    );
    return r ?? false;
  }
}

class ApplianceEditor extends StatefulWidget {
  final Appliance? existing;
  const ApplianceEditor({super.key, this.existing});
  @override
  State<ApplianceEditor> createState() => _ApplianceEditorState();
}

class _ApplianceEditorState extends State<ApplianceEditor> {
  final _form = GlobalKey<FormState>();
  late String _name, _category, _room, _maker, _model, _notes, _source;
  late double _watts, _hours, _standby;
  late int _qty, _days;
  bool _fromLib = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = e?.name ?? '';
    _category = e?.category ?? 'cat_other';
    _room = e?.room ?? ''; _maker = e?.maker ?? ''; _model = e?.model ?? '';
    _notes = e?.notes ?? ''; _source = e?.source ?? 'manual';
    _watts = e?.watts ?? 100; _hours = e?.hoursPerDay ?? 1;
    _standby = e?.standbyWatts ?? 0; _qty = e?.qty ?? 1; _days = e?.daysPerWeek ?? 7;
  }

  void _applyLibrary() {
    final r = kLibrary[_category]!;
    setState(() {
      _watts = (r[0] + r[1]) / 2; // midpoint of the typical range
      _hours = r[2];
      _source = 'library';
      _fromLib = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 18, right: 18, top: 18),
      child: Form(
        key: _form,
        child: ListView(shrinkWrap: true, children: [
          Text(widget.existing == null ? S.t('add_appliance') : S.t('edit_appliance'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _name,
            decoration: InputDecoration(labelText: S.t('appl_name')),
            validator: (v) => (v == null || v.trim().isEmpty) ? S.t('field_required') : null,
            onSaved: (v) => _name = v!.trim(),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _category,
            decoration: InputDecoration(labelText: S.t('appl_category')),
            items: kCategories.map((c) => DropdownMenuItem(value: c, child: Text(S.t(c)))).toList(),
            onChanged: (v) => setState(() => _category = v!),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: Text('${S.t('lib_title')} — ${S.t('lib_note')}'),
              onPressed: _applyLibrary,
            ),
          ),
          if (_fromLib)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(S.t('est_label'), style: const TextStyle(color: WColors.warn, fontSize: 12)),
            ),
          Row(children: [
            Expanded(child: _num('appl_watts', _watts, (v) => _watts = v)),
            const SizedBox(width: 8),
            Expanded(child: _int('appl_qty', _qty, (v) => _qty = v.clamp(1, 99))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _num('appl_hours', _hours, (v) => _hours = v.clamp(0, 24), max: 24)),
            const SizedBox(width: 8),
            Expanded(child: _int('appl_days', _days, (v) => _days = v.clamp(1, 7), max: 7)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _num('appl_standby', _standby, (v) => _standby = v)),
            const SizedBox(width: 8),
            Expanded(child: TextFormField(
              initialValue: _room,
              decoration: InputDecoration(labelText: S.t('appl_room')),
              onSaved: (v) => _room = v?.trim() ?? '',
            )),
          ]),
          const SizedBox(height: 10),
          TextFormField(
            initialValue: _maker,
            decoration: InputDecoration(labelText: S.t('appl_maker')),
            onSaved: (v) => _maker = v?.trim() ?? '',
          ),
          const SizedBox(height: 10),
          TextFormField(
            initialValue: _model,
            decoration: InputDecoration(labelText: S.t('appl_model')),
            onSaved: (v) => _model = v?.trim() ?? '',
          ),
          const SizedBox(height: 10),
          TextFormField(
            initialValue: _notes,
            decoration: InputDecoration(labelText: S.t('appl_notes')),
            onSaved: (v) => _notes = v?.trim() ?? '',
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              _form.currentState!.save();
              final store = context.read<Store>();
              final a = widget.existing ?? Appliance(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                name: _name, category: _category, watts: _watts, hoursPerDay: _hours,
              );
              a.name = _name; a.category = _category; a.watts = _watts;
              a.qty = _qty; a.hoursPerDay = _hours; a.daysPerWeek = _days;
              a.standbyWatts = _standby; a.room = _room; a.maker = _maker;
              a.model = _model; a.notes = _notes; a.source = _source;
              store.putAppliance(a);
              Navigator.pop(context);
            },
            child: Text(S.t('save')),
          ),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  Widget _num(String label, double init, void Function(double) set, {double? max}) {
    return TextFormField(
      initialValue: init.toStringAsFixed(init == init.roundToDouble() ? 0 : 1),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: S.t(label)),
      validator: (v) {
        final d = double.tryParse(v ?? '');
        if (d == null || d < 0) return S.t('invalid_number');
        if (max != null && d > max) return '<= $max';
        return null;
      },
      onSaved: (v) => set(double.parse(v!)),
    );
  }

  Widget _int(String label, int init, void Function(int) set, {int? max}) {
    return TextFormField(
      initialValue: '$init',
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: S.t(label)),
      validator: (v) {
        final d = int.tryParse(v ?? '');
        if (d == null || d < 0) return S.t('invalid_number');
        if (max != null && d > max) return '<= $max';
        return null;
      },
      onSaved: (v) => set(int.parse(v!)),
    );
  }
}
