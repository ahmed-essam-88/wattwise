-- WATTWISE PostgreSQL schema (optional backend; the app works fully on-device).
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  firebase_uid TEXT UNIQUE NOT NULL,
  email TEXT UNIQUE NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);
CREATE TABLE IF NOT EXISTS households (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id UUID REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL DEFAULT 'Home',
  size INT DEFAULT 4,
  currency TEXT DEFAULT 'EGP'
);
CREATE TABLE IF NOT EXISTS appliances (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id UUID REFERENCES households(id) ON DELETE CASCADE,
  name TEXT NOT NULL, category TEXT NOT NULL,
  maker TEXT DEFAULT '', model TEXT DEFAULT '', room TEXT DEFAULT '',
  watts DOUBLE PRECISION NOT NULL, qty INT DEFAULT 1,
  hours_per_day DOUBLE PRECISION NOT NULL, days_per_week INT DEFAULT 7,
  standby_watts DOUBLE PRECISION DEFAULT 0,
  active BOOLEAN DEFAULT TRUE, source TEXT DEFAULT 'manual',
  notes TEXT DEFAULT ''
);
CREATE TABLE IF NOT EXISTS consumption_records (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id UUID REFERENCES households(id) ON DELETE CASCADE,
  recorded_at DATE NOT NULL, meter_kwh DOUBLE PRECISION NOT NULL
);
CREATE TABLE IF NOT EXISTS electricity_bills (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id UUID REFERENCES households(id) ON DELETE CASCADE,
  period_start DATE NOT NULL, period_end DATE NOT NULL,
  prev_reading DOUBLE PRECISION DEFAULT 0, curr_reading DOUBLE PRECISION DEFAULT 0,
  kwh DOUBLE PRECISION NOT NULL, amount DOUBLE PRECISION NOT NULL,
  currency TEXT DEFAULT 'EGP', source TEXT DEFAULT 'manual'
);
CREATE TABLE IF NOT EXISTS tariff_configurations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id UUID REFERENCES households(id) ON DELETE CASCADE,
  use_tiers BOOLEAN DEFAULT FALSE, flat_price DOUBLE PRECISION DEFAULT 0,
  tiers JSONB DEFAULT '[]'
);
CREATE TABLE IF NOT EXISTS savings_goals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id UUID REFERENCES households(id) ON DELETE CASCADE,
  kind TEXT NOT NULL, value DOUBLE PRECISION NOT NULL
);
