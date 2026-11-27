# WATTWISE backend (optional)

The Android app is complete without this backend: all data lives on the phone
and every calculation runs on-device. This folder exists because the project
spec asks for a backend, schema, and API docs.

Why it is not deployed: an always-on server has no genuinely free tier, and
the project's rule is free-only. Self-hosting is a 3-step job when you want it:

1. `pip install -r requirements.txt`
2. Create a PostgreSQL database and run `schema.sql`.
3. `DATABASE_URL=... uvicorn main:app` then implement `current_household()`
   with Firebase Admin token verification.

Interactive API docs are auto-generated at `/docs` once it runs.
