import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'models.dart';
import 'calc.dart';
import 'predict.dart';

/// PDF and CSV export. PDF is English-only: the free PDF engine cannot shape
/// Arabic script. In-app UI is fully Arabic; exported numbers are identical.
class Export {
  Export._();

  static Future<Uint8List> buildPdf({
    required List<Appliance> appliances,
    required List<Bill> bills,
    required List<Reading> readings,
    required String currency,
    required double flat, required bool useTiers, required List<TariffTier> tiers,
    required double emissionFactor,
    required String periodLabel,
  }) async {
    final doc = pw.Document();
    final estMonth = Calc.householdKwhPerMonth(appliances);
    final estCost = Calc.cost(estMonth, flat: flat, useTiers: useTiers, tiers: tiers);
    final top = Calc.topAppliances(appliances, n: 5);
    final forecast = Predict.nextPeriod(bills.map((b) => b.kwh).toList());
    final anomalies = Predict.findAnomalies(
      bills.map((b) => b.kwh).toList(), bills.map((b) => b.periodEnd).toList());

    pw.Widget h(String s) => pw.Text(s,
        style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#0A1628')));
    pw.Widget row(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [pw.Text(k), pw.Text(v)]));

    doc.addPage(pw.MultiPage(
      pageTheme: const pw.PageTheme(margin: pw.EdgeInsets.all(32)),
      build: (ctx) => [
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('WATTWISE Energy Report',
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#2563EB'))),
          pw.Text(periodLabel),
        ]),
        pw.SizedBox(height: 6),
        pw.Text(
            'All values are labeled: MEASURED (your readings/bills), ESTIMATE (calculated), PREDICTION (statistical). Generated ${DateTime.now().toIso8601String().substring(0, 10)}.',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 14),
        h('Household overview'),
        row('Estimated monthly consumption (ESTIMATE)', '${estMonth.toStringAsFixed(1)} kWh'),
        row('Estimated monthly bill (ESTIMATE)',
            estCost > 0 ? '${estCost.toStringAsFixed(2)} $currency' : 'no tariff set'),
        row('Bills recorded (MEASURED)', '${bills.length}'),
        row('Meter readings (MEASURED)', '${readings.length}'),
        pw.SizedBox(height: 12),
        h('Appliance inventory (${appliances.length})'),
        pw.TableHelper.fromTextArray(
          headers: const ['Name', 'Category', 'W (label)', 'Qty', 'h/day', 'd/wk', 'kWh/mo (EST.)'],
          data: appliances
              .map((a) => [a.name, a.category, a.watts.toStringAsFixed(0), '${a.qty}',
                  a.hoursPerDay.toStringAsFixed(1), '${a.daysPerWeek}',
                  Calc.kwhPerMonth(a).toStringAsFixed(1)])
              .toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
          cellStyle: const pw.TextStyle(fontSize: 9),
        ),
        pw.SizedBox(height: 12),
        h('Top consumers (ESTIMATE)'),
        ...top.map((e) => row(e.key.name, '${e.value.toStringAsFixed(1)} kWh/mo')),
        pw.SizedBox(height: 12),
        h('Bill history (MEASURED)'),
        pw.TableHelper.fromTextArray(
          headers: const ['Period', 'kWh', 'Amount'],
          data: bills
              .map((b) => [
                  '${b.periodStart.toIso8601String().substring(0, 10)} - ${b.periodEnd.toIso8601String().substring(0, 10)}',
                  b.kwh.toStringAsFixed(0), '${b.amount.toStringAsFixed(0)} ${b.currency}'])
              .toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
          cellStyle: const pw.TextStyle(fontSize: 9),
        ),
        pw.SizedBox(height: 12),
        h('Prediction (PREDICTION)'),
        if (forecast == null)
          pw.Text('Not enough history (need 3+ billing periods).')
        else ...[
          row('Next period forecast', '${forecast.value.toStringAsFixed(0)} kWh'),
          row('Approximate range', '${forecast.low.toStringAsFixed(0)} - ${forecast.high.toStringAsFixed(0)} kWh'),
          row('Baseline (mean)', '${forecast.baseline.toStringAsFixed(0)} kWh'),
          pw.Text('Method: linear trend over ${forecast.points} periods. Limits: no weather/occupancy data; range shows residual uncertainty.',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        ],
        pw.SizedBox(height: 12),
        h('Anomalies (${anomalies.length})'),
        if (anomalies.isEmpty) pw.Text('None detected (z-score over your records). An anomaly is not proof of a fault.'),
        ...anomalies.map((a) => pw.Text(
            '${a.date.toIso8601String().substring(0, 10)}: observed ${a.observed.toStringAsFixed(0)} outside ${a.expectedLow.toStringAsFixed(0)}-${a.expectedHigh.toStringAsFixed(0)} (${a.method})',
            style: const pw.TextStyle(fontSize: 9))),
        pw.SizedBox(height: 12),
        h('Environmental impact (ESTIMATE)'),
        row('Grid emission factor', '${emissionFactor.toStringAsFixed(3)} kg CO2/kWh (IEA 2023 avg, configurable)'),
        row('CO2 per 100 kWh saved', Calc.co2AvoidedKg(100, emissionFactor).toStringAsFixed(1) + ' kg'),
        pw.SizedBox(height: 10),
        pw.Text('WATTWISE is a calculator on user-entered data, not a live meter.',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
      ],
    ));
    return doc.save();
  }

  static String buildCsv({required List<Appliance> appliances, required List<Bill> bills, required List<Reading> readings}) {
    final b = StringBuffer();
    b.writeln('# WATTWISE export ${DateTime.now().toIso8601String()}');
    b.writeln('# appliances (watts = rated label, not measured)');
    b.writeln('name,category,watts,qty,hours_per_day,days_per_week,standby_w,active,source,est_kwh_month');
    for (final a in appliances) {
      b.writeln('"${a.name}",${a.category},${a.watts},${a.qty},${a.hoursPerDay},${a.daysPerWeek},${a.standbyWatts},${a.active},${a.source},${Calc.kwhPerMonth(a).toStringAsFixed(2)}');
    }
    b.writeln('# bills (measured)');
    b.writeln('period_start,period_end,kwh,amount,currency,source');
    for (final x in bills) {
      b.writeln('${x.periodStart.toIso8601String().substring(0, 10)},${x.periodEnd.toIso8601String().substring(0, 10)},${x.kwh},${x.amount},${x.currency},${x.source}');
    }
    b.writeln('# readings (measured)');
    b.writeln('date,meter_kwh');
    for (final r in readings) {
      b.writeln('${r.date.toIso8601String().substring(0, 10)},${r.value}');
    }
    return b.toString();
  }

  static Future<File> saveToFile(String name, List<int> bytes) async {
    final dir = await getApplicationDocumentsDirectory();
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes, flush: true);
    return f;
  }
}
