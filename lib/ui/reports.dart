import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/export.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  String _period = 'report_monthly';
  bool _busy = false;
  String? _path;

  Future<void> _pdf() async {
    setState(() { _busy = true; _path = null; });
    try {
      final store = context.read<Store>();
      final bytes = await Export.buildPdf(
        appliances: store.appliances, bills: store.bills, readings: store.readings,
        currency: store.currency, flat: store.flatTariff,
        useTiers: store.useTiers, tiers: store.tiers,
        emissionFactor: store.emissionFactor,
        periodLabel: S.t(_period),
      );
      final f = await Export.saveToFile('wattwise_report.pdf', bytes);
      setState(() => _path = f.path);
      await launchUrl(Uri.file(f.path));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _csv() async {
    setState(() { _busy = true; _path = null; });
    try {
      final store = context.read<Store>();
      final csv = Export.buildCsv(
          appliances: store.appliances, bills: store.bills, readings: store.readings);
      final f = await Export.saveToFile('wattwise_export.csv', utf8.encode(csv));
      setState(() => _path = f.path);
      await launchUrl(Uri.file(f.path));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.t('reports'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(S.t('report_note'), style: const TextStyle(fontSize: 12, color: WColors.gray, height: 1.5)),
        )),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'report_weekly', label: Text(S.t('report_weekly'))),
            ButtonSegment(value: 'report_monthly', label: Text(S.t('report_monthly'))),
            ButtonSegment(value: 'report_quarterly', label: Text(S.t('report_quarterly'))),
            ButtonSegment(value: 'report_annual', label: Text(S.t('report_annual'))),
          ],
          selected: {_period},
          onSelectionChanged: (v) => setState(() => _period = v.first),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _busy ? null : _pdf,
          icon: const Icon(Icons.picture_as_pdf),
          label: Text(S.t('report_pdf')),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _busy ? null : _csv,
          icon: const Icon(Icons.table_chart),
          label: Text(S.t('report_csv')),
        ),
        if (_busy) const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
        if (_path != null)
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(_path!, style: const TextStyle(fontSize: 11, color: WColors.gray)),
          ),
      ]),
    );
  }
}
