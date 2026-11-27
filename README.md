# WATTWISE

AI-assisted electricity consumption intelligence and energy optimization.
Flutter (Android), free-only, works fully on-device.

<p align="center"><img src="assets/icon/icon_512.png" width="128"/></p>

## What it does

- **Dashboard**: estimated monthly consumption and bill, recorded totals,
  period comparison, top appliances, insights, trend charts.
- **Appliances**: full CRUD with category, rated watts, quantity, hours/day,
  days/week, standby, rooms, a typical-range reference library (clearly
  labeled estimates), duplicate, active/inactive.
- **Calculation engine**: kWh = kW x hours, daily/weekly/monthly/annual,
  flat or tiered tariff. Rated watts are a label, never treated as a
  measurement.
- **Bill analyzer**: manual entry, meter readings, and on-device OCR
  (ML Kit, free) with a mandatory review-and-correct step. Bill comparison
  and history.
- **Analysis**: consumption patterns, per-category distribution, standby
  estimates, personalized insights, anomaly detection (z-score over your own
  records + consistency checks), environmental impact with a configurable
  grid emission factor (IEA 2023 average, source stated).
- **Prediction**: linear trend over your recorded periods with an honest
  residual-based uncertainty band (never a fake confidence %); explains the
  method, baseline, limits and factors. Schedule-based 7-day estimate.
- **Advisor**: rule-based assistant in Arabic and English that answers from
  your saved data with calculations; it never invents tariffs or savings
  guarantees.
- **Savings planner + what-if simulator**: budget and targets with progress,
  quantified recommendations you can accept or reject, and an alternative
  scenario simulator (hours, watts, quantity, days, tariff) with current vs
  alternative vs difference.
- **Challenges**: 7-day tracking, top-3 appliances, budget, record a bill,
  reduce one device — rewards for completed activities only.
- **Reports**: PDF (English, see limits) and CSV export, weekly / monthly /
  quarterly / annual.
- **Profile**: Arabic RTL + English, dark/light, household, currency, tariff
  (flat or tiers), emission factor, notification preferences, data export,
  account deletion.
- **Auth**: Firebase email/password (free Spark plan) with verification and
  password reset, plus a guest mode that keeps data on the phone.

## Every number is labeled

Measured (your readings/bills) / Calculated estimate / Prediction /
Simulation. The app never mixes them and never pretends to be a live meter.

## Honest limits

- **Prediction is statistics, not magic**: linear trend on your records with
  a real uncertainty band. With fewer than 3 billing periods it says so and
  asks for data instead of guessing.
- **OCR is on-device and imperfect**: extracted bill values must be reviewed
  before saving; the app forces that step.
- **PDF reports are in English** (the free PDF engine cannot shape Arabic).
  The whole app UI is Arabic + English; numbers are identical either way.
- **No live measurement**: WATTWISE calculates from data you enter. It is not
  a meter and claims no real-time monitoring.
- **The FastAPI/PostgreSQL backend** (`backend/`) is provided as documented
  source code but is **not deployed** — an always-on server has no genuinely
  free tier, and the app needs nothing from it.
- **AI claims**: the "AI" here is transparent statistics and rules on your
  own data. No cloud model, no invented accuracy figures.
- The APK is built by CI and has **not been tested on a physical phone yet**.

## Build

CI builds the release APK on every push to `main` and attaches it to a
release: analyze, 23 unit tests, then `flutter build apk --release`.
Firebase config is injected via GitHub Actions secrets as `--dart-define`s;
no keys live in the repo. Without them the app builds and runs in local
guest mode.

## Tech

Flutter 3.x, Material 3, Hive (on-device), fl_chart, pdf, ML Kit text
recognition, firebase_auth, flutter_local_notifications. Optional FastAPI +
PostgreSQL backend under `backend/` (source only).
