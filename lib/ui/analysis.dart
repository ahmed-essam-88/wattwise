import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/calc.dart';
import '../core/models.dart';
import '../core/insights.dart';
import '../core/predict.dart';
import 'app.dart';

class AnalysisPage extends StatelessWidget {
  const AnalysisPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final ar = S.rtl;
    final appliances = store.appliances;
    final bills = store.bills;
    final insights = Insights.build(
        appliances: appliances, bills: bills, readings: store.readings, t: S.t, ar: ar);
    final billAnomalies = Predict.findAnomalies(
        bills.map((b) => b.kwh).toList(), bills.map((b) => b.periodEnd).toList(),
        detail: ar ? 'فاتورة خارج النطاق المعتاد' : 'bill outside the usual range');
    final readingAnomalies = Predict.inconsistentReadings(store.readings);
    final anomalies = [...billAnomalies, ...readingAnomalies];
    final standby = appliances.where((a) => a.active).fold<double>(0, (s, a) => s + Calc.standbyKwhPerMonth(a));
    final co2Per100 = Calc.co2AvoidedKg(100, store.emissionFactor);
    final byCat = <String, double>{};
    for (final a in appliances.where((x) => x.active)) {
      byCat[a.category] = (byCat[a.category] ?? 0) + Calc.kwhPerMonth(a);
    }
    final catList = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final totalCat = catList.fold<double>(0, (s, e) => s + e.value);

    return Scaffold(
      appBar: AppBar(title: Text(S.t('analysis_title'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        // insights
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(S.t('an_insights'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (insights.isEmpty) Text(S.t('no_data_yet')),
            for (final i in insights)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.lightbulb_outline, size: 18, color: WColors.warn),
                  const SizedBox(width: 8),
                  Expanded(child: Text(i.text, style: const TextStyle(height: 1.4))),
                  SourceChip(S.t(srcKey(i.src)), srcColor(S.t(srcKey(i.src)), context)),
                ]),
              ),
          ]),
        )),
        // category distribution
        if (catList.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(S.t('an_appliances'), style: const TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                SourceChip(S.t('src_estimate'), WColors.cyan),
              ]),
              const SizedBox(height: 10),
              SizedBox(
                height: 170,
                child: PieChart(PieChartData(
                  sectionsSpace: 2, centerSpaceRadius: 34,
                  sections: [
                    for (var i = 0; i < catList.length; i++)
                      PieChartSectionData(
                        value: catList[i].value,
                        title: totalCat > 0 ? '${(catList[i].value / totalCat * 100).round()}%' : '',
                        radius: 52,
                        titleStyle: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700),
                        color: Color.lerp(WColors.cyan, WColors.electricBlue, catList.length <= 1 ? 0 : i / (catList.length - 1)),
                      ),
                  ],
                )),
              ),
              const SizedBox(height: 8),
              for (final e in catList)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    Expanded(child: Text(S.t(e.key))),
                    Text('${e.value.toStringAsFixed(1)} ${S.t('kwh')}${S.t('per_month')}'),
                  ]),
                ),
            ]),
          )),
        ],
        // patterns: estimate vs bills
        const SizedBox(height: 8),
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(S.t('an_patterns'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            _row(context, S.t('dash_est_month'),
                '${Calc.householdKwhPerMonth(appliances).toStringAsFixed(1)} ${S.t('kwh')}', S.t('src_estimate')),
            if (bills.isNotEmpty)
              _row(context, ar ? 'متوسط فواتيرك' : 'Your bill average',
                  '${(bills.fold<double>(0, (s, b) => s + b.kwh) / bills.length).toStringAsFixed(1)} ${S.t('kwh')}',
                  S.t('src_bill'))
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(S.t('no_bills'), style: const TextStyle(color: WColors.gray, fontSize: 12)),
              ),
            if (standby > 0)
              _row(context, S.t('advice_standby'),
                  '~${standby.toStringAsFixed(1)} ${S.t('kwh')}${S.t('per_month')}', S.t('src_estimate')),
          ]),
        )),
        // anomalies
        const SizedBox(height: 8),
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(S.t('an_anomalies'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              SourceChip(S.t('src_measured'), WColors.energyGreen),
            ]),
            const SizedBox(height: 6),
            Text(S.t('anomaly_note'), style: const TextStyle(fontSize: 11, color: WColors.gray)),
            const SizedBox(height: 8),
            if (anomalies.isEmpty) Text(S.t('an_no_anomalies')),
            for (final a in anomalies)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: WColors.warn.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: WColors.warn.withValues(alpha: 0.4)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${S.t('observed')}: ${a.observed.toStringAsFixed(1)} — ${a.date.toIso8601String().substring(0, 10)}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (a.expectedHigh > 0)
                    Text('${S.t('expected_range')}: ${a.expectedLow.toStringAsFixed(1)} – ${a.expectedHigh.toStringAsFixed(1)}'),
                  Text('${S.t('method')}: ${a.method}', style: const TextStyle(fontSize: 12, color: WColors.gray)),
                  if (a.detail.isNotEmpty)
                    Text('${S.t('possible_causes')}: ${a.detail}', style: const TextStyle(fontSize: 12)),
                  Text('${S.t('verify_steps')}: ${ar ? "راجع القراءة/الفاتورة الأصلية وقارنها بالعداد." : "Check the original reading/bill against the meter."}',
                      style: const TextStyle(fontSize: 12)),
                ]),
              ),
          ]),
        )),
        // environmental impact
        const SizedBox(height: 8),
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(S.t('an_env'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              SourceChip(S.t('src_estimate'), WColors.cyan),
            ]),
            const SizedBox(height: 8),
            _row(context, '${S.t('co2_avoided')} (100 ${S.t('kwh')})', '${co2Per100.toStringAsFixed(1)} kg', S.t('src_estimate')),
            _row(context, S.t('emission_factor'), '${store.emissionFactor.toStringAsFixed(3)} kg/kWh', S.t('src_estimate')),
            const SizedBox(height: 4),
            Text(S.t('ef_source'), style: const TextStyle(fontSize: 11, color: WColors.gray)),
          ]),
        )),
      ]),
    );
  }

  Widget _row(BuildContext ctx, String k, String v, String src) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(child: Text(k)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          SourceChip(src, srcColor(src, ctx)),
        ]),
      );
}
