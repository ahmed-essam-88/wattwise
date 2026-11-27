import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models.dart';

/// On-device storage (Hive). Everything the app knows lives on the phone.
class Store extends ChangeNotifier {
  late Box _appliances, _bills, _readings, _goals, _challenges, _meta;
  Store._();

  static Future<Store> open() async {
    final s = Store._();
    s._appliances = await Hive.openBox('appliances');
    s._bills = await Hive.openBox('bills');
    s._readings = await Hive.openBox('readings');
    s._goals = await Hive.openBox('goals');
    s._challenges = await Hive.openBox('challenges');
    s._meta = await Hive.openBox('meta');
    return s;
  }

  // ---- meta / settings ----
  String get language => _meta.get('language', defaultValue: 'ar');
  set language(String v) { _meta.put('language', v); notifyListeners(); }
  bool get darkMode => _meta.get('darkMode', defaultValue: true);
  set darkMode(bool v) { _meta.put('darkMode', v); notifyListeners(); }
  String get currency => _meta.get('currency', defaultValue: 'EGP');
  set currency(String v) { _meta.put('currency', v); notifyListeners(); }
  int get householdSize => _meta.get('householdSize', defaultValue: 4);
  set householdSize(int v) { _meta.put('householdSize', v); notifyListeners(); }
  bool get onboarded => _meta.get('onboarded', defaultValue: false);
  set onboarded(bool v) { _meta.put('onboarded', v); notifyListeners(); }
  bool get guestMode => _meta.get('guestMode', defaultValue: false);
  set guestMode(bool v) { _meta.put('guestMode', v); notifyListeners(); }
  double get flatTariff => _meta.get('flatTariff', defaultValue: 0.0);
  set flatTariff(double v) { _meta.put('flatTariff', v); notifyListeners(); }
  bool get useTiers => _meta.get('useTiers', defaultValue: false);
  set useTiers(bool v) { _meta.put('useTiers', v); notifyListeners(); }
  // IEA 2023 world-average grid factor, configurable. Estimate, not measured.
  double get emissionFactor => _meta.get('emissionFactor', defaultValue: 0.475);
  set emissionFactor(double v) { _meta.put('emissionFactor', v); notifyListeners(); }
  bool notifOn(String k) => _meta.get('notif_$k', defaultValue: true);
  setNotif(String k, bool v) { _meta.put('notif_$k', v); notifyListeners(); }
  Map<String, String> get remindersFired =>
      Map<String, String>.from((_meta.get('reminders_fired', defaultValue: <dynamic>[]) as Map)
          .map((k, v) => MapEntry(k.toString(), v.toString())));
  Future<void> markReminderFired(String k, String token) async {
    final m = remindersFired..[k] = token;
    await _meta.put('reminders_fired', m);
  }

  List<TariffTier> get tiers => (_meta.get('tiers', defaultValue: <dynamic>[]) as List)
      .map((e) => TariffTier.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();
  set tiers(List<TariffTier> v) {
    _meta.put('tiers', v.map((e) => e.toMap()).toList());
    notifyListeners();
  }

  // ---- appliances ----
  List<Appliance> get appliances => _appliances.values
      .map((e) => Appliance.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();
  Future<void> putAppliance(Appliance a) async {
    await _appliances.put(a.id, a.toMap());
    bumpChallenge('chal_top3', progress: appliances.length >= 3 ? 1 : 0);
    notifyListeners();
  }
  Future<void> deleteAppliance(String id) async {
    await _appliances.delete(id);
    notifyListeners();
  }

  // ---- bills ----
  List<Bill> get bills {
    final l = _bills.values
        .map((e) => Bill.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    l.sort((a, b) => a.periodStart.compareTo(b.periodStart));
    return l;
  }
  Future<void> putBill(Bill b) async {
    await _bills.put(b.id, b.toMap());
    bumpChallenge('chal_bill', progress: 1);
    notifyListeners();
  }
  Future<void> deleteBill(String id) async {
    await _bills.delete(id);
    notifyListeners();
  }

  // ---- readings ----
  List<Reading> get readings {
    final l = _readings.values
        .map((e) => Reading.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    l.sort((a, b) => a.date.compareTo(b.date));
    return l;
  }
  Future<void> putReading(Reading r) async {
    await _readings.put(r.id, r.toMap());
    // 7-day tracking challenge: distinct reading days this week streak
    bumpChallenge('chal_track7', progress: _readingDays());
    notifyListeners();
  }
  Future<void> deleteReading(String id) async {
    await _readings.delete(id);
    notifyListeners();
  }
  int _readingDays() {
    final days = readings.map((r) => '${r.date.year}-${r.date.month}-${r.date.day}').toSet();
    return days.length.clamp(0, 7);
  }

  // ---- goals ----
  SavingsGoal? goal(String id) {
    final m = _goals.get(id);
    return m == null ? null : SavingsGoal.fromMap(Map<String, dynamic>.from(m as Map));
  }
  Future<void> putGoal(SavingsGoal g) async {
    await _goals.put(g.id, g.toMap());
    if (g.id == 'budget') bumpChallenge('chal_budget', progress: 1);
    notifyListeners();
  }

  // ---- challenges ----
  static const challengeDefs = <String, int>{
    'chal_track7': 7, 'chal_top3': 1, 'chal_budget': 1,
    'chal_bill': 1, 'chal_reduce': 1,
  };
  List<Challenge> get challenges => challengeDefs.entries.map((e) {
        final m = _challenges.get(e.key);
        return m == null
            ? Challenge(e.key, e.value)
            : Challenge.fromMap(Map<String, dynamic>.from(m as Map));
      }).toList();
  void bumpChallenge(String key, {int progress = 0, bool done = false}) {
    final cur = _challenges.get(key);
    final c = cur == null
        ? Challenge(key, challengeDefs[key] ?? 1)
        : Challenge.fromMap(Map<String, dynamic>.from(cur as Map));
    c.progress = progress > c.progress ? progress : c.progress;
    if (done || c.progress >= c.target) {
      c.done = true;
      c.doneAt ??= DateTime.now();
    }
    _challenges.put(key, c.toMap());
  }
  Future<void> markChallengeDone(String key) async {
    bumpChallenge(key, progress: challengeDefs[key] ?? 1);
    notifyListeners();
  }

  Map<String, dynamic> exportAll() => {
        'appliances': appliances.map((e) => e.toMap()).toList(),
        'bills': bills.map((e) => e.toMap()).toList(),
        'readings': readings.map((e) => e.toMap()).toList(),
        'settings': {
          'language': language, 'currency': currency,
          'householdSize': householdSize, 'flatTariff': flatTariff,
          'useTiers': useTiers, 'tiers': tiers.map((e) => e.toMap()).toList(),
          'emissionFactor': emissionFactor,
        },
      };

  Future<void> wipeLocal() async {
    for (final b in [_appliances, _bills, _readings, _goals, _challenges]) {
      await b.clear();
    }
    notifyListeners();
  }
}
