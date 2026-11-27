import 'dart:math';
import 'models.dart';
import 'calc.dart';

class Forecast {
  final double value; // predicted kWh for the next period
  final double low, high; // honest uncertainty band from residuals
  final String method; // human-readable method label key
  final double baseline; // mean of history
  final int points; // data points used
  Forecast(this.value, this.low, this.high, this.method, this.baseline, this.points);
}

class Anomaly {
  final DateTime date;
  final double observed, expectedLow, expectedHigh;
  final String method;
  final String detail;
  Anomaly(this.date, this.observed, this.expectedLow, this.expectedHigh, this.method, this.detail);
}

/// Statistical forecasting on the user's own records. Deliberately simple and
/// honest: linear trend with a residual-based band. No invented accuracy.
class Predict {
  Predict._();

  /// Ordinary least squares on y = a + b*x over equally spaced periods.
  /// Needs >= 3 points; otherwise returns null (UI explains and asks for data).
  static Forecast? nextPeriod(List<double> series) {
    if (series.length < 3) return null;
    final n = series.length;
    final xs = List.generate(n, (i) => i.toDouble());
    final mx = xs.reduce((a, b) => a + b) / n;
    final my = series.reduce((a, b) => a + b) / n;
    var sxy = 0.0, sxx = 0.0;
    for (var i = 0; i < n; i++) {
      sxy += (xs[i] - mx) * (series[i] - my);
      sxx += (xs[i] - mx) * (xs[i] - mx);
    }
    final b = sxx == 0 ? 0.0 : sxy / sxx;
    final a = my - b * mx;
    final pred = (a + b * n).clamp(0.0, double.infinity);
    // Residual standard deviation -> symmetric ~1.28*sd band (roughly 80%).
    final residuals = <double>[
      for (var i = 0; i < n; i++) series[i] - (a + b * xs[i])
    ];
    final sd = n > 2
        ? sqrt(residuals.map((r) => r * r).reduce((x, y) => x + y) / (n - 2))
        : my * 0.2;
    // Never a zero-width band: minimum 5% of the baseline.
    final band = max(1.28 * sd, 0.05 * my);
    return Forecast(pred, max(0.0, pred - band), pred + band,
        'pred_method_lr', my, n);
  }

  /// Next-7-days and tomorrow from appliance schedules (deterministic, labeled
  /// as schedule-based, not learned).
  static double next7DaysFromSchedules(List<Appliance> items) => items
      .where((a) => a.active)
      .fold(0.0, (s, a) => s + Calc.kwhPerWeek(a) + Calc.standbyKwhPerMonth(a) * 7 / Calc.daysPerMonth);

  /// Z-score / moving-average anomaly scan over a labeled series
  /// (bills or reading-derived daily rates).
  static List<Anomaly> findAnomalies(List<double> series, List<DateTime> dates,
      {String detail = ''}) {
    if (series.length < 3) return [];
    final mean = series.reduce((a, b) => a + b) / series.length;
    final sd = sqrt(series.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) / series.length);
    if (sd == 0) return [];
    final out = <Anomaly>[];
    for (var i = 0; i < series.length; i++) {
      final z = (series[i] - mean) / sd;
      if (z.abs() >= 2.0) {
        out.add(Anomaly(
          dates[i], series[i], mean - 2 * sd, mean + 2 * sd,
          'z-score (|z| >= 2 over your records)',
          detail,
        ));
      }
    }
    return out;
  }

  /// Inconsistent user-entered records: negative deltas between readings.
  static List<Anomaly> inconsistentReadings(List<Reading> readings) {
    final out = <Anomaly>[];
    for (var i = 1; i < readings.length; i++) {
      final delta = readings[i].value - readings[i - 1].value;
      if (delta < 0) {
        out.add(Anomaly(readings[i].date, readings[i].value, 0, 0,
            'consistency check', 'reading lower than the previous one'));
      }
    }
    return out;
  }
}
