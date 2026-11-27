import 'models.dart';

/// The calculation engine. Every formula is documented; every result can be
/// traced to user input. Rated watts are a label, never a measurement.
class Calc {
  Calc._();
  static const daysPerMonth = 30.44; // average Gregorian month

  /// kWh per day for one appliance: kW x hours x quantity.
  static double kwhPerDay(Appliance a) =>
      a.watts / 1000.0 * a.hoursPerDay * a.qty;

  /// Scales daily use by weekly frequency (daysPerWeek/7).
  static double kwhPerWeek(Appliance a) => kwhPerDay(a) * a.daysPerWeek;
  static double kwhPerMonth(Appliance a) => kwhPerWeek(a) * daysPerMonth / 7;
  static double kwhPerYear(Appliance a) => kwhPerWeek(a) * 52;

  /// Standby draw runs the remaining hours of the day, every day.
  static double standbyKwhPerMonth(Appliance a) =>
      a.standbyWatts / 1000.0 * (24 - a.hoursPerDay.clamp(0, 24)) * a.qty * daysPerMonth;

  static double householdKwhPerMonth(List<Appliance> items) => items
      .where((a) => a.active)
      .fold(0.0, (s, a) => s + kwhPerMonth(a) + standbyKwhPerMonth(a));

  /// Cost of [kwh] under flat or tiered tariff. Returns 0 when no tariff set:
  /// we never assume rates.
  static double cost(double kwh, {required double flat, required bool useTiers, required List<TariffTier> tiers}) {
    if (kwh <= 0) return 0;
    if (!useTiers) return flat <= 0 ? 0 : kwh * flat;
    if (tiers.isEmpty) return 0;
    final sorted = [...tiers]..sort((a, b) => a.from.compareTo(b.from));
    var remaining = kwh, total = 0.0;
    for (final t in sorted) {
      if (remaining <= 0) break;
      final width = t.to < 0 ? double.infinity : (t.to - t.from);
      if (width <= 0) continue;
      final take = remaining < width ? remaining : width;
      total += take * t.price;
      remaining -= take;
    }
    return total;
  }

  /// Per-appliance monthly cost share, descending.
  static List<MapEntry<Appliance, double>> topAppliances(List<Appliance> items, {int n = 5}) {
    final list = items.where((a) => a.active).map((a) => MapEntry(a, kwhPerMonth(a))).toList()
      ..sort((x, y) => y.value.compareTo(x.value));
    return list.take(n).toList();
  }

  /// Monthly kWh series from bills (actual) — used for trends and forecasts.
  static List<double> monthlySeriesFromBills(List<Bill> bills) =>
      bills.map((b) => b.kwh).toList();

  /// Daily kWh between consecutive meter readings (measured).
  static List<double> dailyRatesFromReadings(List<Reading> readings) {
    final out = <double>[];
    for (var i = 1; i < readings.length; i++) {
      final days = readings[i].date.difference(readings[i - 1].date).inHours / 24.0;
      final delta = readings[i].value - readings[i - 1].value;
      if (days > 0 && delta >= 0) out.add(delta / days);
    }
    return out;
  }

  /// Estimated CO2 (kg) for [kwh] saved, using a configurable grid factor.
  static double co2AvoidedKg(double kwhSaved, double factorKgPerKwh) =>
      kwhSaved > 0 ? kwhSaved * factorKgPerKwh : 0;
}
