# Testing

- `flutter test` runs 23 unit tests: the calculation engine (spec example
  1000W x 3h = 3 kWh included), tariff math, forecast and anomaly logic, and
  the advisor (it must cite real data and never invent tariffs).
- `flutter analyze` is clean apart from deprecation infos.
- CI (`.github/workflows/build.yml`) runs analyze + tests on every push
  before building the release APK.
- Not done: on-device UI tests and a real-phone pass. The APK has not been
  tested on a physical phone yet.
