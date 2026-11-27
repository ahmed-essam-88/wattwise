import 'calc.dart';
import 'models.dart';
import 'notify.dart';
import 'predict.dart';
import 'store.dart';
import 'strings.dart';

/// Reminder rules. Pure decision logic in [dueReminders] so every rule is
/// unit-tested; the [Reminders.check] glue reads the Store and fires local
/// notifications. Everything is on-device and free: reminders are evaluated
/// when the app opens, plus one inexact weekly digest scheduled with the OS.
/// No reminder ever invents data: bodies restate stored dates/estimates and
/// keep the measured/estimate labeling.

/// Which reminders are due right now.
/// Returns key -> dedupe token. A reminder fires only when its token differs
/// from the one in [lastFired], so each condition notifies once per period:
///   missing  -> once per day while no fresh reading exists
///   bill     -> once per billing period end
///   unusual  -> once per calendar month
///   budget   -> once per calendar month
Map<String, String> dueReminders({
  required DateTime now,
  DateTime? lastReading,
  DateTime? lastBillEnd,
  double? projectedMonthKwh, // current-month projection (estimate)
  double? avgPrevMonthsKwh,  // average of previous full months (measured bills)
  double? budgetKwh,         // user's monthly kWh budget goal, if set
  Map<String, String> lastFired = const {},
  Set<String> enabled = const {'bill', 'missing', 'unusual', 'budget'},
}) {
  String day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  String month(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
  final due = <String, String>{};
  void consider(String key, bool condition, String token) {
    if (!enabled.contains(key) || !condition) return;
    if (lastFired[key] == token) return;
    due[key] = token;
  }

  consider('missing',
      lastReading == null || now.difference(lastReading).inDays >= 5,
      'missing:${day(now)}');

  if (lastBillEnd != null) {
    final untilEnd = lastBillEnd.difference(now).inDays;
    // Period ends within 2 days, or ended up to 14 days ago with no newer bill.
    consider('bill', untilEnd <= 2 && untilEnd >= -14,
        'bill:${day(lastBillEnd)}');
  }

  if (projectedMonthKwh != null && avgPrevMonthsKwh != null && avgPrevMonthsKwh > 0) {
    consider('unusual', projectedMonthKwh > 1.3 * avgPrevMonthsKwh,
        'unusual:${month(now)}');
  }

  if (projectedMonthKwh != null && budgetKwh != null && budgetKwh > 0) {
    consider('budget', projectedMonthKwh > budgetKwh, 'budget:${month(now)}');
  }

  return due;
}

/// Store-facing glue. Not part of the unit-tested pure logic.
class Reminders {
  Reminders._();

  /// Shared inputs for both firing and dashboard preview.
  static ({DateTime? lastReading, DateTime? lastBillEnd, double? projected, double? avgPrev})
      _inputs(Store store) {
    final readings = store.readings;
    final bills = store.bills;
    final lastReading = readings.isEmpty
        ? null
        : readings.map((r) => r.date).reduce((a, b) => a.isAfter(b) ? a : b);
    final lastBillEnd = bills.isEmpty
        ? null
        : bills.map((b) => b.periodEnd).reduce((a, b) => a.isAfter(b) ? a : b);

    final series = Calc.monthlySeriesFromBills(bills);
    double? projected;
    double? avgPrev;
    if (series.length >= 2) {
      projected = Predict.nextPeriod(series)?.value;
      avgPrev = series.reduce((a, b) => a + b) / series.length;
    } else if (store.appliances.isNotEmpty) {
      // Schedule-based estimate, labeled as such in the body.
      projected = Calc.householdKwhPerMonth(store.appliances);
    }
    return (lastReading: lastReading, lastBillEnd: lastBillEnd,
        projected: projected, avgPrev: avgPrev);
  }

  /// What would be due now, ignoring fire history. For the dashboard's
  /// "Reminders" section; never fires a notification.
  static Map<String, String> preview(Store store) {
    final i = _inputs(store);
    final enabled = {
      for (final k in ['bill', 'missing', 'unusual', 'budget'])
        if (store.notifOn(k)) k,
    };
    return dueReminders(
      now: DateTime.now(),
      lastReading: i.lastReading,
      lastBillEnd: i.lastBillEnd,
      projectedMonthKwh: i.projected,
      avgPrevMonthsKwh: i.avgPrev,
      budgetKwh: store.goal('budget')?.value,
      enabled: enabled,
    );
  }

  static String bodyFor(String key) => _body(key);

  static Future<void> check(Store store) async {
    final i = _inputs(store);
    final lastReading = i.lastReading;
    final lastBillEnd = i.lastBillEnd;
    final projected = i.projected;
    final avgPrev = i.avgPrev;

    final enabled = {
      for (final k in ['bill', 'missing', 'unusual', 'budget'])
        if (store.notifOn(k)) k,
    };
    final due = dueReminders(
      now: DateTime.now(),
      lastReading: lastReading,
      lastBillEnd: lastBillEnd,
      projectedMonthKwh: projected,
      avgPrevMonthsKwh: avgPrev,
      budgetKwh: store.goal('budget')?.value,
      lastFired: store.remindersFired,
      enabled: enabled,
    );
    if (due.isEmpty) return;

    const ids = {'missing': 101, 'bill': 102, 'unusual': 103, 'budget': 104};
    for (final e in due.entries) {
      await Notify.show(ids[e.key]!, S.t('notif_${e.key}'), _body(e.key));
      await store.markReminderFired(e.key, e.value);
    }
  }

  static String _body(String key) {
    switch (key) {
      case 'missing':
        return S.t('rem_missing_b');
      case 'bill':
        return S.t('rem_bill_b');
      case 'unusual':
        return S.t('rem_unusual_b');
      case 'budget':
        return S.t('rem_budget_b');
      default:
        return '';
    }
  }

  /// Inexact weekly digest via the OS alarm; survives app restarts, free.
  static Future<void> scheduleWeeklyDigest(Store store) async {
    if (!store.notifOn('weekly')) return;
    await Notify.periodic(
        100, S.t('app_name'), S.t('rem_weekly_b'));
  }
}
