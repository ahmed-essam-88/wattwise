import 'models.dart';
import 'calc.dart';
import 'predict.dart';

/// Rule-based energy advisor. Transparent: answers cite the data used.
/// No cloud AI, no invented tariffs or savings guarantees.
class Advisor {
  final List<Appliance> appliances;
  final List<Bill> bills;
  final List<Reading> readings;
  final double flat;
  final bool useTiers;
  final List<TariffTier> tiers;
  final String currency;
  Advisor({
    required this.appliances, required this.bills, required this.readings,
    required this.flat, required this.useTiers, required this.tiers,
    required this.currency,
  });

  static bool _has(String q, List<String> keys) {
    final s = q.toLowerCase();
    return keys.any((k) => s.contains(k));
  }

  String answer(String q, bool ar) {
    if (_has(q, ['kwh', 'كيلووات', 'كيلو وات', 'وحدة'])) return _kwh(ar);
    if (_has(q, ['أكتر', 'اكثر', 'most', 'highest', 'أعلى', 'اعلى', 'يسحب', 'uses the most'])) return _top(ar);
    if (_has(q, ['فاتورة', 'bill', 'invoice'])) return _bill(ar);
    if (_has(q, ['وفر', 'وفّر', 'save', 'saving', 'توفير', 'reduce', 'قلل'])) return _saving(ar);
    if (_has(q, ['توقع', 'predict', 'forecast', 'الشهر الجاي', 'next month'])) return _forecast(ar);
    if (_has(q, ['استعداد', 'standby'])) return _standby(ar);
    if (_has(q, ['تكييف', 'ac', 'air condition'])) return _category('cat_ac', ar);
    if (_has(q, ['ثلاجة', 'fridge', 'refrigerator'])) return _category('cat_fridge', ar);
    if (_has(q, ['سخان', 'heater'])) return _category('cat_heater', ar);
    if (_has(q, ['تعريفة', 'tariff', 'سعر', 'price'])) return _tariff(ar);
    if (_has(q, ['مرحبا', 'اهلا', 'أهلا', 'hello', 'hi', 'هاي'])) {
      return ar ? 'أهلاً! اسألني عن استهلاكك، الفواتير، أو طرق التوفير.' : 'Hi! Ask me about your consumption, bills, or how to save.';
    }
    return _fallback(ar);
  }

  String _kwh(bool ar) => ar
      ? 'الكيلووات.ساعة (kWh) هي وحدة الطاقة اللي الفاتورة بتحاسبك عليها. الحساب: القدرة بالكيلووات × ساعات التشغيل. مثال: جهاز 1000 وات شغال 3 ساعات = 3 ك.و.س.'
      : 'A kilowatt-hour (kWh) is the energy unit your bill charges for. Formula: power in kW x hours. Example: a 1000 W device running 3 hours uses 3 kWh.';

  String _top(bool ar) {
    final top = Calc.topAppliances(appliances, n: 3);
    if (top.isEmpty) {
      return ar ? 'لسه مفيش أجهزة مسجلة. ضيف أجهزتك الأول وبعدين اسألني.' : 'No appliances recorded yet. Add your devices first, then ask me.';
    }
    final total = Calc.householdKwhPerMonth(appliances);
    final lines = top.map((e) =>
        '${e.key.name}: ${e.value.toStringAsFixed(1)} kWh/${ar ? "شهر" : "mo"} (${total > 0 ? (e.value / total * 100).round() : 0}%)');
    return ar
        ? 'أعلى أجهزتك استهلاكاً (تقدير من بياناتك):\n${lines.join('\n')}'
        : 'Your top appliances (estimated from your data):\n${lines.join('\n')}';
  }

  String _bill(bool ar) {
    if (bills.isEmpty) {
      return ar
          ? 'مفيش فواتير مسجلة. الفاتورة = الاستهلاك (ك.و.س) × سعر التعريفة + رسوم ثابتة. ضيف فاتورة وأنا أفصلهالك.'
          : 'No bills recorded. A bill = consumption (kWh) x tariff price + fixed fees. Add one and I will break it down.';
    }
    final b = bills.last;
    final rate = b.kwh > 0 ? b.amount / b.kwh : 0;
    return ar
        ? 'آخر فاتورة: ${b.kwh.toStringAsFixed(0)} ك.و.س بمبلغ ${b.amount.toStringAsFixed(0)} ${b.currency}. يعني متوسط السعر الفعلي ${rate.toStringAsFixed(2)} ${b.currency}/ك.و.س (محسوب من فاتورتك، مش افتراض).'
        : 'Latest bill: ${b.kwh.toStringAsFixed(0)} kWh for ${b.amount.toStringAsFixed(0)} ${b.currency}. Your effective rate is ${rate.toStringAsFixed(2)} ${b.currency}/kWh (calculated from your bill, not assumed).';
  }

  String _saving(bool ar) {
    final top = Calc.topAppliances(appliances, n: 1);
    if (top.isEmpty) {
      return ar ? 'ضيف أجهزتك الأول عشان أحسبلك توفير حقيقي من بياناتك.' : 'Add your appliances first so I can compute real savings from your data.';
    }
    final a = top.first.key;
    final saved = Calc.kwhPerMonth(a) / (a.hoursPerDay > 0 ? a.hoursPerDay : 1);
    final money = Calc.cost(saved, flat: flat, useTiers: useTiers, tiers: tiers);
    final moneyTxt = money > 0
        ? (ar ? ' (~${money.toStringAsFixed(0)} $currency)' : ' (~${money.toStringAsFixed(0)} $currency)')
        : '';
    return ar
        ? 'أكبر فرصة عندك: ${a.name}. تقليل ساعة يومياً يوفر ~${saved.toStringAsFixed(1)} ك.و.س/شهر$moneyTxt (تقدير من بياناتك، مش ضمان).'
        : 'Your biggest opportunity: ${a.name}. One hour less per day saves ~${saved.toStringAsFixed(1)} kWh/month$moneyTxt (estimate from your data, not a guarantee).';
  }

  String _forecast(bool ar) {
    final f = Predict.nextPeriod(bills.map((b) => b.kwh).toList());
    if (f == null) {
      final sched = Predict.next7DaysFromSchedules(appliances);
      return ar
          ? 'محتاج 3 فترات فواتير مسجلة على الأقل لتوقع موثوق. من جداول أجهزتك، الأسبوع الجاي ~${sched.toStringAsFixed(1)} ك.و.س (تقدير من الجداول).'
          : 'I need 3+ recorded billing periods for a reliable forecast. From your appliance schedules, next 7 days ~${sched.toStringAsFixed(1)} kWh (schedule-based estimate).';
    }
    return ar
        ? 'الشهر الجاي المتوقع: ~${f.value.toStringAsFixed(0)} ك.و.س (نطاق تقريبي ${f.low.toStringAsFixed(0)}–${f.high.toStringAsFixed(0)}). طريقة الحساب: اتجاه خطي على ${f.points} فترات مسجلة.'
        : 'Next month forecast: ~${f.value.toStringAsFixed(0)} kWh (rough range ${f.low.toStringAsFixed(0)}–${f.high.toStringAsFixed(0)}). Method: linear trend over ${f.points} recorded periods.';
  }

  String _standby(bool ar) {
    final s = appliances.where((a) => a.active).fold<double>(0, (x, a) => x + Calc.standbyKwhPerMonth(a));
    return ar
        ? 'وضع الاستعداد عندك مقدر بحوالي ${s.toStringAsFixed(1)} ك.و.س/شهر (من القيم اللي دخلتها). فصل الأجهزة نهائياً يلغي الجزء ده.'
        : 'Your standby draw is estimated at ${s.toStringAsFixed(1)} kWh/month (from your entered values). Unplugging removes that share.';
  }

  String _category(String cat, bool ar) {
    final list = appliances.where((a) => a.active && a.category == cat).toList();
    if (list.isEmpty) {
      return ar ? 'مفيش أجهزة من الفئة دي مسجلة عندك.' : 'You have no recorded devices in that category.';
    }
    final k = list.fold<double>(0, (s, a) => s + Calc.kwhPerMonth(a));
    return ar
        ? 'الفئة دي بتستهلك ~${k.toStringAsFixed(1)} ك.و.س/شهر (تقدير). التكييف والسخان من أكبر المستهلكين عادة؛ راجع ساعات التشغيل.'
        : 'That category uses ~${k.toStringAsFixed(1)} kWh/month (estimated). ACs and water heaters are usually the big ones; review operating hours.';
  }

  String _tariff(bool ar) {
    if (useTiers && tiers.isNotEmpty) {
      final txt = tiers.map((t) => '${t.from.toStringAsFixed(0)}–${t.to < 0 ? "∞" : t.to.toStringAsFixed(0)}: ${t.price}').join(', ');
      return ar ? 'تعريفتك بالشرائح: $txt (من إعداداتك).' : 'Your tiered tariff: $txt (from your settings).';
    }
    if (flat > 0) {
      return ar ? 'سعرك الموحد: $flat $currency/ك.و.س (من إعداداتك).' : 'Your flat rate: $flat $currency/kWh (from your settings).';
    }
    return ar
        ? 'لسه محددتش تعريفة. من الإعدادات دخّل سعر الكيلووات من فاتورتك — أنا عمري ما بفترض أسعار.'
        : 'You have not set a tariff yet. Enter your kWh price from a bill in settings — I never assume rates.';
  }

  String _fallback(bool ar) => ar
      ? 'أقدر أساعدك في: معنى kWh، تفسير الفاتورة، أكبر الأجهزة استهلاكاً، طرق التوفير، شرح التوقعات. اسألني عن أي واحدة.'
      : 'I can help with: what a kWh is, bill breakdowns, your biggest appliances, saving ideas, and forecast explanations. Ask about any of them.';
}
