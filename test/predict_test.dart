import 'package:flutter_test/flutter_test.dart';
import 'package:wattwise/core/predict.dart';
import 'package:wattwise/core/models.dart';

void main() {
  test('forecast needs 3+ points', () {
    expect(Predict.nextPeriod([100]), isNull);
    expect(Predict.nextPeriod([100, 110]), isNull);
  });
  test('linear trend on steady growth predicts next point', () {
    final f = Predict.nextPeriod([100, 110, 120, 130])!;
    expect(f.value, closeTo(140, 1e-6));
    expect(f.baseline, closeTo(115, 1e-9));
    expect(f.low, lessThan(f.value));
    expect(f.high, greaterThan(f.value));
  });
  test('flat series predicts flat with band', () {
    final f = Predict.nextPeriod([100, 100, 100])!;
    expect(f.value, closeTo(100, 1e-6));
  });
  test('anomaly detection flags a spike', () {
    final dates = List.generate(6, (i) => DateTime(2026, i + 1, 1));
    final a = Predict.findAnomalies([100, 102, 98, 101, 99, 400], dates);
    expect(a.length, 1);
    expect(a.first.observed, 400);
    expect(a.first.date, dates[5]);
  });
  test('no anomalies on short or flat series', () {
    expect(Predict.findAnomalies([1, 2], [DateTime(2026), DateTime(2026, 2)]), isEmpty);
    expect(Predict.findAnomalies([5, 5, 5, 5],
        List.generate(4, (i) => DateTime(2026, i + 1))), isEmpty);
  });
  test('inconsistent readings: negative delta flagged', () {
    final rs = [
      Reading(id: '1', date: DateTime(2026, 1, 1), value: 100),
      Reading(id: '2', date: DateTime(2026, 2, 1), value: 90),
    ];
    expect(Predict.inconsistentReadings(rs).length, 1);
  });
}
