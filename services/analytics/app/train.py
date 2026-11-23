"""Trenowanie i ocena prognozy zużycia energii — wyniki w MLflow.

    python -m app.train            # wszystkie liczniki energii
    python -m app.train --days 7   # backtest na ostatnich 7 dniach

Dla każdego licznika: model „profil godzina-dzień tygodnia” budowany z 28 dni
historii *przed* danym dniem prognozuje zużycie tego dnia; porównujemy z
rzeczywistością (MAE, MAPE). Przebieg trafia do MLflow (parametry, metryki,
profil jako artefakt), a model do rejestru modeli `energy-forecast`.
Do MLflow trafia tylko identyfikator urządzenia — bez nazw i danych osobowych.
"""

from __future__ import annotations

import argparse
import asyncio
import json
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

import httpx
import mlflow
import numpy as np
import pandas as pd

from .analytics import hourly_profile, increments
from .config import get_settings
from .data import SupabaseSource

MODEL_NAME = "energy-forecast"


class ProfileForecaster(mlflow.pyfunc.PythonModel):
    """Model do rejestru: dla wejścia z kolumną `ts` zwraca prognozowaną moc [W]."""

    def __init__(self, profile: dict[str, list[float | None]], fallback: float):
        self.profile = profile
        self.fallback = fallback

    def predict(self, context, model_input: pd.DataFrame, params=None):  # noqa: ARG002
        ts = pd.to_datetime(model_input["ts"])
        out = []
        for t in ts:
            vals = self.profile["weekend" if t.dayofweek >= 5 else "weekday"]
            v = vals[t.hour]
            out.append(self.fallback if v is None else v)
        return np.array(out)


def daily_actual(df: pd.DataFrame) -> pd.Series:
    d = increments(df["energy"])
    return d.groupby(d.index.normalize()).sum()


def predict_day(history: pd.DataFrame, day: pd.Timestamp) -> float | None:
    profile = hourly_profile(history)
    if profile is None:
        return None
    fallback = float(history["power"].dropna().mean())
    key = "weekend" if day.dayofweek >= 5 else "weekday"
    hourly = [v if v is not None else fallback for v in profile[key]]
    return float(sum(hourly)) / 1000  # 24 × średnia moc [W] × 1 h → kWh


def backtest(df: pd.DataFrame, days: int) -> dict:
    actual = daily_actual(df)
    today = df.index.max().normalize()
    rows = []
    for i in range(days, 0, -1):
        day = today - pd.Timedelta(days=i)
        hist = df[(df.index < day) & (df.index >= day - pd.Timedelta(days=28))]
        if len(hist) < 24 or day not in actual.index:
            continue
        pred = predict_day(hist, day)
        if pred is None:
            continue
        rows.append({"day": day.date().isoformat(), "actual_kwh": float(actual[day]), "predicted_kwh": pred})
    if not rows:
        return {"rows": [], "metrics": {}}
    a = np.array([r["actual_kwh"] for r in rows])
    p = np.array([r["predicted_kwh"] for r in rows])
    nz = a > 0.01
    return {
        "rows": rows,
        "metrics": {
            "mae_kwh": float(np.mean(np.abs(a - p))),
            "mape_pct": float(np.mean(np.abs((a[nz] - p[nz]) / a[nz])) * 100) if nz.any() else float("nan"),
            "bias_kwh": float(np.mean(p - a)),
            "days_evaluated": float(len(rows)),
        },
    }


async def energy_meters(settings) -> list[str]:
    async with httpx.AsyncClient(timeout=20) as c:
        r = await c.get(
            settings.supabase_url.rstrip("/") + "/rest/v1/devices",
            params={"type": "eq.energy_meter", "select": "id"},
            headers={"apikey": settings.supabase_secret_key, "Authorization": f"Bearer {settings.supabase_secret_key}"},
        )
        r.raise_for_status()
        return [d["id"] for d in r.json()]


async def main(days: int) -> None:
    settings = get_settings()
    if not settings.mlflow_tracking_uri:
        raise SystemExit("Ustaw MLFLOW_TRACKING_URI w .env")
    mlflow.set_tracking_uri(settings.mlflow_tracking_uri)
    mlflow.set_experiment(settings.mlflow_experiment)
    source = SupabaseSource(settings.supabase_url, settings.supabase_secret_key, settings.timezone)
    now = datetime.now(ZoneInfo(settings.timezone))

    for device_id in await energy_meters(settings):
        df = await source.samples(device_id, now - timedelta(days=28 + days + 1), now)
        if df.empty or "energy" not in df.columns or "power" not in df.columns:
            print(f"{device_id}: brak danych — pomijam")
            continue
        result = backtest(df, days)
        profile = hourly_profile(df[df.index >= pd.Timestamp(now - timedelta(days=28))])
        fallback = float(df["power"].dropna().mean())
        with mlflow.start_run(run_name=f"forecast · {device_id[:8]}"):
            mlflow.set_tags({"device_id": device_id, "model_type": "hour-of-week profile"})
            mlflow.log_params({
                "method": "hour-of-week profile",
                "history_days": 28,
                "backtest_days": days,
                "samples": len(df),
                "history_span_days": round((df.index.max() - df.index.min()).total_seconds() / 86400, 1),
            })
            if result["metrics"]:
                mlflow.log_metrics({k: v for k, v in result["metrics"].items() if not np.isnan(v)})
            mlflow.log_text(json.dumps(result["rows"], indent=2), "backtest.json")
            mlflow.log_text(json.dumps(profile, indent=2), "profile.json")
            mlflow.pyfunc.log_model(
                name="model",
                python_model=ProfileForecaster(profile, fallback),
                registered_model_name=MODEL_NAME,
                input_example=pd.DataFrame({"ts": [now.isoformat()]}),
            )
        print(f"{device_id}: {result['metrics'] or 'za mało historii do backtestu'}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--days", type=int, default=7)
    asyncio.run(main(ap.parse_args().days))
