import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/calc.dart';
import '../core/models.dart';
import '../core/insights.dart';
import '../core/reminders.dart';
import 'app.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final ar = S.rtl;
    final appliances = store.appliances;
    final bills = store.bills;
    final estMonth = Calc.householdKwhPerMonth(appliances);
    final estCost = Calc.cost(estMonth, flat: store.flatTariff, useTiers: store.useTiers, tiers: store.tiers);
    final recorded = bills.fold<double>(0, (s, b) => s + b.kwh);
    final top = Calc.topAppliances(appliances, n: 3);
    final insights = Insights.build(
      appliances: appliances, bills: bills, readings: store.readings,
      t: S.t, ar: ar,
    ).take(3).toList();

    String? vsPrev;
    if (bills.length >= 2 && bills[bills.length - 2].kwh > 0) {
      final pct = (bills.last.kwh - bills[bills.length - 2].kwh) / bills[bills.length - 2].kwh * 100;
      vsPrev = '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(0)}%';
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          ShaderMask(
            shaderCallback: (r) => WColors.boltGradient.createShader(r),
            child: const Icon(Icons.bolt, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 6),
          Text(S.t('app_name'), style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2)),
        ]),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (appliances.isEmpty && bills.isEmpty)
            Card(child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(S.t('no_data_yet'), textAlign: TextAlign.center),
            )),
          Row(children: [
            Expanded(child: StatCard(
              title: S.t('dash_est_month'),
              value: '${estMonth.toStringAsFixed(0)} ${S.t('kwh')}',
              srcLabel: S.t('src_estimate'), srcColor: WColors.cyan, icon: Icons.calculate,
            )),
            Expanded(child: StatCard(
              title: S.t('dash_est_bill'),
              value: estCost > 0 ? '${estCost.toStringAsFixed(0)} ${store.currency}' : '—',
              srcLabel: S.t('src_estimate'), srcColor: WColors.cyan, icon: Icons.payments_outlined,
            )),
          ]),
          Row(children: [
            Expanded(child: StatCard(
              title: S.t('dash_recorded'),
              value: '${recorded.toStringAsFixed(0)} ${S.t('kwh')}',
              srcLabel: S.t('src_bill'), srcColor: WColors.energyGreen, icon: Icons.receipt_long,
            )),
            Expanded(child: StatCard(
              title: S.t('dash_vs_prev'),
              value: vsPrev ?? '—',
              srcLabel: S.t('src_bill'), srcColor: WColors.energyGreen, icon: Icons.compare_arrows,
            )),
          ]),
          if (bills.isNotEmpty) ...[
            const SizedBox(height: 8),
            Card(child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(S.t('dash_trend'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  SourceChip(S.t('src_bill'), WColors.energyGreen),
                ]),
                const SizedBox(height: 14),
                SizedBox(
                  height: 150,
                  child: BarChart(BarChartData(
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, gi, rod, ri) => BarTooltipItem(
                          '${rod.toY.toStringAsFixed(0)} ${S.t('kwh')}',
                          const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ),
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(), rightTitles: const AxisTitles(),
                      bottomTitles: AxisTitles(sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('${v.toInt() + 1}', style: const TextStyle(fontSize: 10, color: WColors.gray)),
                        ),
                      )),
                      leftTitles: const AxisTitles(),
                    ),
                    barGroups: [
                      for (var i = 0; i < bills.length; i++)
                        BarChartGroupData(x: i, barRods: [
                          BarChartRodData(
                            toY: bills[i].kwh, width: 16,
                            borderRadius: BorderRadius.circular(4),
                            gradient: WColors.boltGradient,
                          ),
                        ]),
                    ],
                  )),
                ),
              ]),
            )),
          ],
          if (top.isNotEmpty) ...[
            const SizedBox(height: 8),
            Card(child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(S.t('dash_top'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  SourceChip(S.t('src_estimate'), WColors.cyan),
                ]),
                const SizedBox(height: 8),
                for (final e in top)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.electrical_services, color: WColors.cyan),
                    title: Text(e.key.name),
                    trailing: Text('${e.value.toStringAsFixed(1)} ${S.t('kwh')}${S.t('per_month')}'),
                  ),
              ]),
            )),
          ],
          if (insights.isNotEmpty) ...[
            const SizedBox(height: 8),
            Card(child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(S.t('dash_insights'), style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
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
          ],
          // Upcoming reminders (from the same rules as notifications; preview only)
          Builder(builder: (_) {
            final due = Reminders.preview(store);
            if (due.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Card(child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(S.t('dash_reminders'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  for (final k in due.keys)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.notification_important_outlined,
                          size: 20, color: WColors.warn),
                      title: Text(S.t('notif_$k'), style: const TextStyle(fontSize: 14)),
                      subtitle: Text(Reminders.bodyFor(k),
                          style: const TextStyle(fontSize: 12, height: 1.35)),
                    ),
                ]),
              )),
            );
          }),
          // Saving opportunities (quantified, from the recommendations engine)
          Builder(builder: (_) {
            final recs = Insights.recommendations(
              appliances: appliances, flat: store.flatTariff,
              useTiers: store.useTiers, tiers: store.tiers, t: S.t, ar: ar,
            ).take(2).toList();
            if (recs.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Card(child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(S.t('dash_tips'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    SourceChip(S.t('src_estimate'), WColors.cyan),
                  ]),
                  const SizedBox(height: 6),
                  for (final r in recs)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.eco_outlined, size: 20, color: WColors.energyGreen),
                      title: Text(r['title'] as String, style: const TextStyle(fontSize: 14)),
                      subtitle: Text(r['how'] as String,
                          style: const TextStyle(fontSize: 12, height: 1.35)),
                    ),
                ]),
              )),
            );
          }),
          // Recent activity (latest readings and bills, newest first)
          Builder(builder: (_) {
            final events = <(DateTime, String, IconData)>[
              for (final r in store.readings) (r.date, S.t('readings'), Icons.electric_meter),
              for (final b in store.bills) (b.periodEnd, S.t('bills'), Icons.receipt_long),
            ]..sort((a, b) => b.$1.compareTo(a.$1));
            if (events.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Card(child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(S.t('dash_recent'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    SourceChip(S.t('src_bill'), WColors.energyGreen),
                  ]),
                  const SizedBox(height: 6),
                  for (final e in events.take(4))
                    ListTile(
                      dense: true,
                      leading: Icon(e.$3, size: 20, color: WColors.gray),
                      title: Text(e.$2, style: const TextStyle(fontSize: 14)),
                      trailing: Text(
                        '${e.$1.day.toString().padLeft(2, '0')}/${e.$1.month.toString().padLeft(2, '0')}/${e.$1.year}',
                        style: const TextStyle(fontSize: 12, color: WColors.gray),
                      ),
                    ),
                ]),
              )),
            );
          }),
          const SizedBox(height: 10),
          Card(child: ListTile(
            leading: const Icon(Icons.verified_user_outlined, color: WColors.energyGreen),
            title: Text(S.t('honesty_title'), style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(S.t('honesty_body'), style: const TextStyle(fontSize: 12, height: 1.4)),
          )),
        ],
      ),
    );
  }
}
