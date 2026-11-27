import 'package:flutter_test/flutter_test.dart';
import 'package:wattwise/core/calc.dart';
import 'package:wattwise/core/models.dart';

Appliance mk({double watts = 1000, int qty = 1, double hours = 3, int days = 7, double standby = 0}) =>
    Appliance(id: 'x', name: 't', category: 'cat_other', watts: watts, qty: qty,
        hoursPerDay: hours, daysPerWeek: days, standbyWatts: standby);

void main() {
  test('1000W x 3h = 3 kWh/day (the spec example)', () {
    expect(Calc.kwhPerDay(mk()), closeTo(3.0, 1e-9));
  });
  test('weekly respects days per week', () {
    expect(Calc.kwhPerWeek(mk(days: 2)), closeTo(6.0, 1e-9));
  });
  test('quantity scales linearly', () {
    expect(Calc.kwhPerDay(mk(qty: 4)), closeTo(12.0, 1e-9));
  });
  test('monthly uses 30.44-day average month', () {
    expect(Calc.kwhPerMonth(mk()), closeTo(3 * 7 * 30.44 / 7, 1e-6));
  });
  test('standby runs on remaining hours', () {
    final a = mk(watts: 0, hours: 4, standby: 10);
    expect(Calc.standbyKwhPerMonth(a), closeTo(0.01 * 20 * 30.44, 1e-6));
  });
  test('flat tariff cost', () {
    expect(Calc.cost(100, flat: 1.5, useTiers: false, tiers: []), 150);
  });
  test('no tariff means zero, never assumed', () {
    expect(Calc.cost(100, flat: 0, useTiers: false, tiers: []), 0);
    expect(Calc.cost(100, flat: 2, useTiers: true, tiers: []), 0);
  });
  test('tiered tariff splits across brackets', () {
    final tiers = [TariffTier(0, 50, 1.0), TariffTier(50, -1, 2.0)];
    expect(Calc.cost(80, flat: 0, useTiers: true, tiers: tiers), closeTo(50 + 60, 1e-9));
  });
  test('inactive appliances excluded from household total', () {
    final on = mk();
    final off = mk()..active = false;
    expect(Calc.householdKwhPerMonth([on, off]),
        closeTo(Calc.kwhPerMonth(on), 1e-9));
  });
  test('daily rates from readings skip negative deltas', () {
    final rs = [
      Reading(id: '1', date: DateTime(2026, 1, 1), value: 100),
      Reading(id: '2', date: DateTime(2026, 1, 11), value: 130),
      Reading(id: '3', date: DateTime(2026, 1, 21), value: 120), // bad
    ];
    final rates = Calc.dailyRatesFromReadings(rs);
    expect(rates.length, 1);
    expect(rates.first, closeTo(3.0, 1e-9));
  });
  test('co2 avoided', () {
    expect(Calc.co2AvoidedKg(100, 0.475), closeTo(47.5, 1e-9));
    expect(Calc.co2AvoidedKg(-5, 0.475), 0);
  });
}
