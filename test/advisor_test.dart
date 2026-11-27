import 'package:flutter_test/flutter_test.dart';
import 'package:wattwise/core/advisor.dart';
import 'package:wattwise/core/models.dart';
import 'package:wattwise/core/calc.dart';

void main() {
  final ac = Appliance(id: '1', name: 'AC', category: 'cat_ac',
      watts: 2000, hoursPerDay: 8, daysPerWeek: 7);
  Advisor mk({List<Bill> bills = const []}) => Advisor(
      appliances: [ac], bills: bills, readings: const [],
      flat: 1.5, useTiers: false, tiers: const [], currency: 'EGP');

  test('kwh explanation contains the formula', () {
    expect(mk().answer('what is a kWh?', false), contains('power in kW'));
    expect(mk().answer('يعني ايه كيلووات', true), contains('القدرة'));
  });
  test('top appliance answer cites real computed data', () {
    final a = mk().answer('what uses the most electricity?', false);
    expect(a, contains('AC'));
    expect(a, contains(Calc.kwhPerMonth(ac).toStringAsFixed(1)));
  });
  test('no data -> asks for data instead of inventing numbers', () {
    final empty = Advisor(appliances: const [], bills: const [], readings: const [],
        flat: 0, useTiers: false, tiers: const [], currency: 'EGP');
    expect(empty.answer('what uses the most?', false), contains('No appliances'));
  });
  test('never invents tariffs', () {
    final noTariff = Advisor(appliances: [ac], bills: const [], readings: const [],
        flat: 0, useTiers: false, tiers: const [], currency: 'EGP');
    expect(noTariff.answer('what is my tariff?', false), contains('never assume'));
  });
  test('bill explanation computes effective rate from the bill', () {
    final adv = mk(bills: [
      Bill(id: 'b', periodStart: DateTime(2026, 1), periodEnd: DateTime(2026, 2),
          kwh: 200, amount: 400),
    ]);
    expect(adv.answer('explain my bill', false), contains('2.00'));
  });
  test('arabic saving advice works', () {
    expect(mk().answer('عايز أوفر كهرباء', true), contains('AC'));
  });
}
