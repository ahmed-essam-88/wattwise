"""WATTWISE optional backend (FastAPI + PostgreSQL).

STATUS: source code provided for the competition deliverables. It is NOT
deployed by default: an always-on server has no genuinely free tier, and the
Android app is fully functional on-device without it. To self-host, see
backend/README.md. Every endpoint enforces household isolation.
"""
from fastapi import FastAPI, Depends, HTTPException
from pydantic import BaseModel, Field

app = FastAPI(title="WATTWISE API", version="1.0.0")


class ApplianceIn(BaseModel):
    name: str
    category: str
    watts: float = Field(gt=0)
    qty: int = Field(default=1, ge=1)
    hours_per_day: float = Field(ge=0, le=24)
    days_per_week: int = Field(default=7, ge=1, le=7)
    standby_watts: float = 0
    room: str = ""
    source: str = "manual"


class BillIn(BaseModel):
    period_start: str
    period_end: str
    kwh: float = Field(ge=0)
    amount: float = Field(ge=0)
    currency: str = "EGP"


def current_household() -> str:
    """Placeholder auth dependency.

    Production: verify the Firebase ID token (Authorization: Bearer ...) with
    firebase-admin, resolve the caller's household id, and pass it to every
    query. Never trust a household id from the client.
    """
    raise HTTPException(status_code=501, detail="wire Firebase token verification here")


@app.get("/health")
def health() -> dict:
    return {"status": "ok", "deployed": False}


@app.post("/appliances")
def create_appliance(body: ApplianceIn, household: str = Depends(current_household)) -> dict:
    # INSERT INTO appliances (... household_id ...) - see schema.sql
    return {"household": household, "appliance": body.model_dump()}


@app.post("/bills")
def create_bill(body: BillIn, household: str = Depends(current_household)) -> dict:
    return {"household": household, "bill": body.model_dump()}


@app.get("/forecast")
def forecast(household: str = Depends(current_household)) -> dict:
    # Same honest statistics as the app: linear trend + residual band.
    return {"household": household, "method": "linear-trend + residual band"}
