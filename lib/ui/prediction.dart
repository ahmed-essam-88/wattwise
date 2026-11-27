import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/calc.dart';
import '../core/predict.dart';
import 'app.dart';

class PredictionPage extends StatelessWidget {
  const PredictionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final ar = S.rtl;
    final series = store.bills.map((b) => b.kwh).toList();
    final f = Predict.nextPeriod(series);
    final sched7 = Predict.next7DaysFromSchedules(store.appliances);
    final estCost = f == null ? 0.0
        : Calc.cost(f.value, flat: store.flatTariff, useTiers: store.useTiers, tiers: store.tiers);

    return Scaffold(
      appBar: AppBar(title: Text(S.t('pred_title'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(S.t('pred_honest'), style: const TextStyle(fontSize: 12, color: WColors.gray, height: 1.5)),
        )),
        if (f == null)
          Card(child: Padding(
            padding: const EdgeInsets.all(18),
            child: Text(S.t('pred_need_data'), textAlign: TextAlign.center, style: const TextStyle(height: 1.5)),
          ))
        else ...[
          Row(children: [
            Expanded(child: StatCard(
              title: S.t('pred_next_month'),
              value: '~${f.value.toStringAsFixed(0)} ${S.t('kwh')}',
              srcLabel: S.t('src_prediction'), srcColor: WColors.warn, icon: Icons.trending_up,
            )),
            Expanded(child: StatCard(
              title: S.t('pred_expense'),
              value: estCost > 0 ? '~${estCost.toStringAsFixed(0)} ${store.currency}' : '—',
              srcLabel: S.t('src_prediction'), srcColor: WColors.warn, icon: Icons.payments_outlined,
            )),
          ]),
          Card(child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('${S.t('pred_conf')}: ${f.low.toStringAsFixed(0)} – ${f.high.toStringAsFixed(0)} ${S.t('kwh')}'),
                const Spacer(),
                SourceChip(S.t('src_prediction'), WColors.warn),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                height: 170,
                child: LineChart(LineChartData(
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => [
                        for (final sp in spots)
                          LineTooltipItem(
                            '${sp.y.toStringAsFixed(0)} ${S.t('kwh')}',
                            const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(), rightTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) => Text('${v.toInt() + 1}',
                          style: const TextStyle(fontSize: 10, color: WColors.gray)),
                    )),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [for (var i = 0; i < series.length; i++) FlSpot(i.toDouble(), series[i])],
                      color: WColors.energyGreen, barWidth: 3, isCurved: false,
                      dotData: const FlDotData(show: true),
                    ),
                    LineChartBarData(
                      spots: [
                        FlSpot((series.length - 1).toDouble(), series.last),
                        FlSpot(series.length.toDouble(), f.value),
                      ],
                      color: WColors.warn, barWidth: 3,
                      dashArray: [6, 4],
                      dotData: const FlDotData(show: true),
                    ),
                  ],
                )),
              ),
              const SizedBox(height: 8),
              Text('${S.t('method')}: ${S.t('pred_method_lr')} (${f.points})',
                  style: const TextStyle(fontSize: 12, color: WColors.gray)),
              Text('${S.t('pred_baseline')}: ${f.baseline.toStringAsFixed(0)} ${S.t('kwh')}',
                  style: const TextStyle(fontSize: 12, color: WColors.gray)),
              Text('${S.t('pred_limits')}: ${ar ? "لا يوجد بيانات طقس أو إشغال؛ النطاق يعكس تشتت سجلاتك." : "No weather or occupancy inputs; the band reflects your record spread."}',
                  style: const TextStyle(fontSize: 12, color: WColors.gray)),
              Text('${S.t('pred_factors')}: ${ar ? "اتجاه فواتيرك التاريخي + جداول أجهزتك." : "Your bill trend + appliance schedules."}',
                  style: const TextStyle(fontSize: 12, color: WColors.gray)),
            ]),
          )),
        ],
        const SizedBox(height: 8),
        StatCard(
          title: S.t('pred_next_week'),
          value: '~${sched7.toStringAsFixed(1)} ${S.t('kwh')}',
          srcLabel: S.t('src_estimate'), srcColor: WColors.cyan, icon: Icons.schedule,
        ),
        Padding(
          padding: const EdgeInsets.all(6),
          child: Text('${S.t('method')}: ${S.t('pred_method_sched')}',
              style: const TextStyle(fontSize: 11, color: WColors.gray)),
        ),
      ]),
    );
  }
}
