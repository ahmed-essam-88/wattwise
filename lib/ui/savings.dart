import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/calc.dart';
import '../core/models.dart';
import '../core/insights.dart';
import 'app.dart';

/// Savings planner (budget, target, recommendations with accept/reject)
/// + what-if simulator (alternative scenario vs current, clearly labeled).
class SavingsPage extends StatefulWidget {
  const SavingsPage({super.key});
  @override
  State<SavingsPage> createState() => _SavingsPageState();
}

class _SavingsPageState extends State<SavingsPage> {
  final Set<String> _accepted = {}, _rejected = {};
  // simulator state
  String? _simId;
  double? _simHours, _simWatts, _simTariff;
  int? _simQty, _simDays;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final ar = S.rtl;
    final estMonth = Calc.householdKwhPerMonth(store.appliances);
    final estCost = Calc.cost(estMonth, flat: store.flatTariff, useTiers: store.useTiers, tiers: store.tiers);
    final budget = store.goal('budget');
    final target = store.goal('target');
    final recs = Insights.recommendations(
      appliances: store.appliances, flat: store.flatTariff,
      useTiers: store.useTiers, tiers: store.tiers, t: S.t, ar: ar,
    );

    return Scaffold(
      appBar: AppBar(title: Text(S.t('save_plan'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Row(children: [
          Expanded(child: StatCard(
            title: S.t('budget'),
            value: budget == null ? '—' : '${budget.value.toStringAsFixed(0)} ${store.currency}',
            srcLabel: S.t('src_measured'), srcColor: WColors.energyGreen, icon: Icons.account_balance_wallet_outlined,
            onTap: () => _setGoal(context, store, 'budget', budget?.value),
          )),
          Expanded(child: StatCard(
            title: S.t('target_kwh'),
            value: target == null ? '—' : target.value.toStringAsFixed(0),
            srcLabel: S.t('src_measured'), srcColor: WColors.energyGreen, icon: Icons.flag_outlined,
            onTap: () => _setGoal(context, store, 'target', target?.value),
          )),
        ]),
        if (budget != null && estCost > 0)
          Card(child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${S.t('dash_est_bill')}: ${estCost.toStringAsFixed(0)} / ${budget.value.toStringAsFixed(0)} ${store.currency}')),
                SourceChip(S.t('src_estimate'), WColors.cyan),
              ]),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (estCost / budget.value).clamp(0, 1),
                color: estCost <= budget.value ? WColors.energyGreen : WColors.danger,
                minHeight: 8, borderRadius: BorderRadius.circular(4),
              ),
            ]),
          )),
        const SizedBox(height: 8),
        Text(S.t('recommendations'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 6),
        if (recs.isEmpty) Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(S.t('no_data_yet'), textAlign: TextAlign.center),
        )),
        for (var i = 0; i < recs.length; i++)
          Builder(builder: (_) {
            final r = recs[i];
            final id = '$i';
            final state = _accepted.contains(id) ? 'accepted' : _rejected.contains(id) ? 'rejected' : null;
            return Card(child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(r['title'], style: const TextStyle(fontWeight: FontWeight.w700))),
                  SourceChip(S.t(srcKey(r['src'] as Src)), srcColor(S.t(srcKey(r['src'] as Src)), context)),
                ]),
                const SizedBox(height: 6),
                Text('${S.t('rec_how')}: ${r['how']}', style: const TextStyle(fontSize: 13, height: 1.4)),
                Text('${S.t('rec_impact')}: ${(r['kwh'] as double).toStringAsFixed(1)} ${S.t('kwh')}${S.t('per_month')}'
                    '${(r['money'] as double) > 0 ? ' (~${(r['money'] as double).toStringAsFixed(0)} ${store.currency})' : ''}',
                    style: const TextStyle(fontSize: 13, color: WColors.energyGreen)),
                const SizedBox(height: 8),
                if (state == null)
                  Row(children: [
                    TextButton.icon(onPressed: () => setState(() => _accepted.add(id)),
                        icon: const Icon(Icons.check, size: 18), label: Text(S.t('accept'))),
                    TextButton.icon(onPressed: () => setState(() => _rejected.add(id)),
                        icon: const Icon(Icons.close, size: 18), label: Text(S.t('reject'))),
                  ])
                else
                  Text(S.t(state), style: TextStyle(
                      color: state == 'accepted' ? WColors.energyGreen : WColors.gray,
                      fontWeight: FontWeight.w700)),
              ]),
            ));
          }),
        const SizedBox(height: 14),
        // ---- what-if simulator ----
        Row(children: [
          Text(S.t('sim_title'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(width: 8),
          SourceChip(S.t('src_simulation'), WColors.warn),
        ]),
        Text(S.t('sim_note'), style: const TextStyle(fontSize: 11, color: WColors.gray)),
        const SizedBox(height: 8),
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: _simulator(context, store),
        )),
      ]),
    );
  }

  Widget _simulator(BuildContext context, Store store) {
    final items = store.appliances.where((a) => a.active).toList();
    if (items.isEmpty) return Text(S.t('sim_pick'));
    final sel = items.firstWhere((a) => a.id == _simId, orElse: () => items.first);
    final hours = _simHours ?? sel.hoursPerDay;
    final watts = _simWatts ?? sel.watts;
    final qty = _simQty ?? sel.qty;
    final days = _simDays ?? sel.daysPerWeek;
    final tariff = _simTariff ?? (store.useTiers ? 0.0 : store.flatTariff);

    final curKwh = Calc.kwhPerMonth(sel);
    final alt = Appliance.fromMap(sel.toMap())
      ..hoursPerDay = hours ..watts = watts ..qty = qty ..daysPerWeek = days;
    final altKwh = Calc.kwhPerMonth(alt);
    final useFlat = !store.useTiers;
    final curCost = Calc.cost(curKwh, flat: tariff, useTiers: store.useTiers, tiers: store.tiers);
    final altCost = Calc.cost(altKwh, flat: tariff, useTiers: store.useTiers, tiers: store.tiers);
    final diffK = altKwh - curKwh, diffC = altCost - curCost;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      DropdownButtonFormField<String>(
        value: sel.id,
        decoration: InputDecoration(labelText: S.t('sim_pick')),
        items: items.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
        onChanged: (v) => setState(() {
          _simId = v; _simHours = null; _simWatts = null; _simQty = null; _simDays = null;
        }),
      ),
      const SizedBox(height: 8),
      _slider('${S.t('sim_hours')}: ${hours.toStringAsFixed(1)}', hours, 0, 24,
          (v) => setState(() => _simHours = v)),
      _slider('${S.t('sim_watts')}: ${watts.toStringAsFixed(0)}', watts, 1, (sel.watts * 2).clamp(100, 5000),
          (v) => setState(() => _simWatts = v)),
      _slider('${S.t('sim_qty')}: $qty', qty.toDouble(), 1, 20,
          (v) => setState(() => _simQty = v.round()), divisions: 19),
      _slider('${S.t('sim_days')}: $days', days.toDouble(), 1, 7,
          (v) => setState(() => _simDays = v.round()), divisions: 6),
      if (useFlat)
        _slider('${S.t('sim_tariff')}: ${tariff.toStringAsFixed(2)}', tariff, 0, 10,
            (v) => setState(() => _simTariff = v)),
      const Divider(height: 24),
      Row(children: [
        Expanded(child: _col(S.t('sim_current'),
            '${curKwh.toStringAsFixed(1)} ${S.t('kwh')}',
            curCost > 0 ? '${curCost.toStringAsFixed(0)} ${store.currency}' : '—')),
        Expanded(child: _col(S.t('sim_alt'),
            '${altKwh.toStringAsFixed(1)} ${S.t('kwh')}',
            altCost > 0 ? '${altCost.toStringAsFixed(0)} ${store.currency}' : '—')),
        Expanded(child: _col(S.t('sim_diff'),
            '${diffK >= 0 ? '+' : ''}${diffK.toStringAsFixed(1)}',
            diffC != 0 ? '${diffC >= 0 ? '+' : ''}${diffC.toStringAsFixed(0)}' : '—',
            color: diffK <= 0 ? WColors.energyGreen : WColors.danger)),
      ]),
    ]);
  }

  Widget _col(String t, String a, String b, {Color? color}) => Column(children: [
        Text(t, style: const TextStyle(fontSize: 12, color: WColors.gray)),
        const SizedBox(height: 4),
        Text(a, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: color)),
        Text(b, style: TextStyle(fontSize: 12, color: color ?? WColors.gray)),
      ]);

  Widget _slider(String label, double v, double min, double max, void Function(double) set, {int? divisions}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 13)),
      Slider(value: v.clamp(min, max), min: min, max: max, divisions: divisions, onChanged: set),
    ]);
  }

  Future<void> _setGoal(BuildContext context, Store store, String id, double? cur) async {
    final c = TextEditingController(text: cur?.toStringAsFixed(0) ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.t(id == 'budget' ? 'set_budget' : 'set_target')),
        content: TextField(
          controller: c, keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: id == 'budget' ? store.currency : S.t('kwh')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(S.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(S.t('save'))),
        ],
      ),
    );
    if (ok == true) {
      final v = double.tryParse(c.text);
      if (v != null && v > 0) store.putGoal(SavingsGoal(id, v));
    }
  }
}
