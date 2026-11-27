import 'models.dart';
import 'calc.dart';
import 'predict.dart';

class Insight {
  final String text; // already localized by caller-side builder
  final Src src;
  Insight(this.text, this.src);
}

/// Rule-based insight generation. Every claim cites the data behind it.
class Insights {
  Insights._();

  /// Returns localized insight lines. [t] resolves string keys.
  static List<Insight> build({
    required List<Appliance> appliances,
    required List<Bill> bills,
    required List<Reading> readings,
    required String Function(String) t,
    required bool ar,
  }) {
    final out = <Insight>[];
    final active = appliances.where((a) => a.active).toList();
    if (active.isNotEmpty) {
      final total = Calc.householdKwhPerMonth(appliances);
      final top = Calc.topAppliances(appliances, n: 1);
      if (top.isNotEmpty && total > 0) {
        final share = (top.first.value / total * 100).round();
        out.add(Insight(
          ar
              ? '${top.first.key.name} بيمثل حوالي $share% من استهلاكك التقديري الشهري.'
              : '${top.first.key.name} accounts for about $share% of your estimated monthly consumption.',
          Src.estimate,
        ));
      }
      final standby = active.fold<double>(0, (s, a) => s + Calc.standbyKwhPerMonth(a));
      if (standby > 5) {
        out.add(Insight(
          ar
              ? 'أجهزتك ممكن تستهلك ~${standby.round()} ك.و.س/شهر في وضع الاستعداد.'
              : 'Your devices may draw ~${standby.round()} kWh/month on standby.',
          Src.estimate,
        ));
      }
    }
    if (bills.length >= 2) {
      final last = bills[bills.length - 1].kwh, prev = bills[bills.length - 2].kwh;
      if (prev > 0) {
        final pct = ((last - prev) / prev * 100);
        final dir = pct >= 0 ? (ar ? 'زيادة' : 'up') : (ar ? 'انخفاض' : 'down');
        out.add(Insight(
          ar
              ? 'آخر فاتورة $dir ${pct.abs().round()}% عن اللي قبلها.'
              : 'Your latest bill is $dir ${pct.abs().round()}% from the one before.',
          Src.bill,
        ));
      }
    }
    if (readings.length < 2 && bills.isEmpty) {
      out.add(Insight(
        ar ? 'ضيف قراءات عداد أو فاتورة عشان التحليل يبقى أدق.' : 'Add meter readings or a bill to sharpen the analysis.',
        Src.measured,
      ));
    }
    final anomalies = Predict.findAnomalies(
      bills.map((b) => b.kwh).toList(),
      bills.map((b) => b.periodEnd).toList(),
    );
    if (anomalies.isNotEmpty) {
      out.add(Insight(
        ar
            ? 'فيه ${anomalies.length} فترة استهلاك خارج النطاق المعتاد — راجعها في كشف الشذوذ.'
            : '${anomalies.length} billing period(s) fall outside your usual range — review them in anomaly detection.',
        Src.bill,
      ));
    }
    return out;
  }

  /// Personalized saving recommendations with quantified, explained effects.
  static List<Map<String, dynamic>> recommendations({
    required List<Appliance> appliances,
    required double flat, required bool useTiers, required List<TariffTier> tiers,
    required String Function(String) t,
    required bool ar,
  }) {
    final recs = <Map<String, dynamic>>[];
    final top = Calc.topAppliances(appliances, n: 3);
    for (final e in top) {
      final a = e.key;
      if (a.hoursPerDay > 1) {
        final savedKwh = Calc.kwhPerMonth(a) / a.hoursPerDay; // one hour less/day
        final money = Calc.cost(savedKwh, flat: flat, useTiers: useTiers, tiers: tiers);
        recs.add({
          'title': ar ? 'قلل ${a.name} ساعة واحدة يومياً' : 'Run ${a.name} one hour less daily',
          'how': ar
              ? 'ساعة أقل يومياً = ${savedKwh.toStringAsFixed(1)} ك.و.س أقل في الشهر (حساب من بياناتك).'
              : 'One hour less per day = ${savedKwh.toStringAsFixed(1)} kWh less per month (calculated from your data).',
          'kwh': savedKwh, 'money': money, 'src': Src.estimate,
        });
      }
    }
    final lights = appliances.where((a) => a.active && a.category == 'cat_light' && a.watts >= 40).toList();
    if (lights.isNotEmpty) {
      final cur = lights.fold<double>(0, (s, a) => s + Calc.kwhPerMonth(a));
      // LED swap scenario: same lumens at ~15% of the watts (documented assumption).
      final saved = cur * 0.85;
      recs.add({
        'title': ar ? 'بدّل الإضاءة العادية بـ LED' : 'Swap regular lighting for LED',
        'how': ar
            ? 'LED بيدي نفس الإضاءة بحوالي 15% من الوات (افتراض معروف). التوفير التقديري: ${saved.toStringAsFixed(1)} ك.و.س/شهر.'
            : 'LED gives similar light at ~15% of the watts (documented assumption). Estimated saving: ${saved.toStringAsFixed(1)} kWh/month.',
        'kwh': saved,
        'money': Calc.cost(saved, flat: flat, useTiers: useTiers, tiers: tiers),
        'src': Src.simulation,
      });
    }
    final standby = appliances.where((a) => a.active).fold<double>(0, (s, a) => s + Calc.standbyKwhPerMonth(a));
    if (standby > 3) {
      recs.add({
        'title': ar ? 'افصل الأجهزة من الاستعداد' : 'Unplug standby devices',
        'how': ar
            ? 'فصل الاستعداد ممكن يوفر ~${standby.toStringAsFixed(1)} ك.و.س/شهر (تقدير من قيمك).'
            : 'Cutting standby could save ~${standby.toStringAsFixed(1)} kWh/month (estimated from your values).',
        'kwh': standby,
        'money': Calc.cost(standby, flat: flat, useTiers: useTiers, tiers: tiers),
        'src': Src.estimate,
      });
    }
    return recs;
  }
}
