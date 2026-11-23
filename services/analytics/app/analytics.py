"""Obliczenia do wykresów — czyste funkcje na DataFrame (indeks: czas lokalny).

Wszystko, co rysuje aplikacja, powstaje tutaj:
  - serie w przedziałach (średnia, min, max, ostatnia) dla dowolnych kluczy,
  - statystyki okresu i zużycie energii (odporne na zerowanie licznika),
  - zużycie dzienne z kosztem, dzienne min/max temperatury,
  - profil godzinowy (dni robocze / weekend),
  - prognoza dnia i miesiąca z kosztem,
  - anomalie zużycia względem typowego profilu godzinowego.
"""

from __future__ import annotations

from datetime import datetime, timedelta
from typing import Any

import numpy as np
import pandas as pd

RANGES: dict[str, tuple[timedelta, int]] = {
    "24h": (timedelta(hours=24), 15),
    "7d": (timedelta(days=7), 120),
    "30d": (timedelta(days=30), 360),
}

DEFAULT_KEYS: dict[str, list[str]] = {
    "energy_meter": ["power", "energy"],
    "counter": ["value"],
    "thermometer": ["temperature", "humidity"],
    "humidity": ["humidity"],
    "sensor": ["value"],
}

PHASE_KEYS = [f"{k}{i}" for k in ("power", "voltage", "current") for i in (1, 2, 3)]


def _f(x: Any) -> float | None:
    return None if x is None or (isinstance(x, float) and np.isnan(x)) else round(float(x), 3)


def window(df: pd.DataFrame, start: datetime, end: datetime) -> pd.DataFrame:
    return df.loc[(df.index >= start) & (df.index < end)]


def series(df: pd.DataFrame, start: datetime, bucket_minutes: int, keys: list[str]) -> dict[str, list[dict]]:
    """Seria w przedziałach czasu: avg/min/max/last dla każdego klucza."""
    out: dict[str, list[dict]] = {}
    for key in keys:
        if key not in df.columns:
            continue
        s = df[key].dropna()
        if s.empty:
            continue
        g = s.resample(f"{bucket_minutes}min", origin=pd.Timestamp(start)).agg(["mean", "min", "max", "last"]).dropna()
        out[key] = [
            {"t": t.isoformat(), "avg": _f(r["mean"]), "min": _f(r["min"]), "max": _f(r["max"]), "last": _f(r["last"])}
            for t, r in g.iterrows()
        ]
    return out


def increments(s: pd.Series) -> pd.Series:
    """Przyrosty licznika narastającego, odporne na błędy danych:
    spadki (wyzerowanie, wymiana licznika) i nierealne skoki (glitch, luka
    w danych z innym stanem) liczymy jako 0."""
    d = s.dropna().diff().clip(lower=0)
    positive = d[d > 0]
    if positive.empty:
        return d.fillna(0)
    cap = max(5.0, 20 * float(positive.median()))
    return d.where(d <= cap, 0).fillna(0)


def used(s: pd.Series) -> float:
    """Przyrost licznika w okresie (zob. increments)."""
    s = s.dropna()
    if len(s) < 2:
        return 0.0
    return float(increments(s).sum())


def stats(df: pd.DataFrame, key: str) -> dict[str, float | None] | None:
    if key not in df.columns or df[key].dropna().empty:
        return None
    s = df[key].dropna()
    return {"avg": _f(s.mean()), "min": _f(s.min()), "max": _f(s.max()), "last": _f(s.iloc[-1])}


def daily_usage(df: pd.DataFrame, key: str, days: int, now: datetime, price: float | None) -> list[dict]:
    """Zużycie na dzień (kWh lub jednostka licznika) + koszt; dzisiejszy dzień oznaczony jako częściowy."""
    if key not in df.columns:
        return []
    s = df[key].dropna()
    if len(s) < 2:
        return []
    d = increments(s)
    per_day = d.groupby(d.index.normalize()).sum()
    first_day = (now - timedelta(days=days - 1)).replace(hour=0, minute=0, second=0, microsecond=0)
    per_day = per_day[per_day.index >= pd.Timestamp(first_day)]
    today = pd.Timestamp(now).normalize()
    return [
        {
            "date": day.date().isoformat(),
            "value": _f(v),
            "cost": _f(v * price) if price is not None else None,
            "partial": bool(day == today),
        }
        for day, v in per_day.items()
    ]


def daily_range(df: pd.DataFrame, key: str, days: int, now: datetime) -> list[dict]:
    """Dzienne min / średnia / max (np. temperatura)."""
    if key not in df.columns:
        return []
    s = df[key].dropna()
    first_day = (now - timedelta(days=days - 1)).replace(hour=0, minute=0, second=0, microsecond=0)
    s = s[s.index >= pd.Timestamp(first_day)]
    if s.empty:
        return []
    g = s.groupby(s.index.normalize()).agg(["min", "mean", "max"])
    return [{"date": d.date().isoformat(), "min": _f(r["min"]), "avg": _f(r["mean"]), "max": _f(r["max"])} for d, r in g.iterrows()]


def hourly_profile(df: pd.DataFrame, key: str = "power") -> dict[str, list[float | None]] | None:
    """Średnia wartość w każdej godzinie doby, osobno dni robocze i weekend."""
    if key not in df.columns or df[key].dropna().empty:
        return None
    s = df[key].dropna()
    weekend = s.index.dayofweek >= 5
    out: dict[str, list[float | None]] = {}
    for name, mask in (("weekday", ~weekend), ("weekend", weekend)):
        by_hour = s[mask].groupby(s[mask].index.hour).mean()
        out[name] = [_f(by_hour.get(h)) for h in range(24)]
    return out


def _profile_power(profile: dict[str, list[float | None]], fallback: float, ts: pd.Timestamp) -> float:
    vals = profile["weekend" if ts.dayofweek >= 5 else "weekday"]
    v = vals[ts.hour]
    if v is None:  # brak danych dla tej godziny w tym typie dnia → druga lista → średnia
        other = profile["weekday" if ts.dayofweek >= 5 else "weekend"][ts.hour]
        v = other if other is not None else fallback
    return v


def forecast(df: pd.DataFrame, now: datetime, price: float | None) -> dict | None:
    """Prognoza zużycia na dziś i na cały miesiąc (profil godzina-dzień tygodnia z 28 dni)."""
    if "power" not in df.columns or "energy" not in df.columns:
        return None
    hist = df[df.index >= pd.Timestamp(now - timedelta(days=28))]
    profile = hourly_profile(hist)
    if profile is None:
        return None
    fallback = float(hist["power"].dropna().mean())
    now_ts = pd.Timestamp(now)
    midnight = now_ts.normalize()
    month_start = midnight.replace(day=1)
    next_month = (month_start + pd.offsets.MonthBegin(1)).normalize()

    def remaining_kwh(start: pd.Timestamp, end: pd.Timestamp) -> float:
        total = 0.0
        t = start
        while t < end:
            nxt = min(t.floor("h") + pd.Timedelta(hours=1), end)
            total += _profile_power(profile, fallback, t) * (nxt - t).total_seconds() / 3600 / 1000
            t = nxt
        return total

    today_so_far = used(df.loc[df.index >= midnight, "energy"])
    month_so_far = used(df.loc[df.index >= month_start, "energy"])
    today_rest = remaining_kwh(now_ts, midnight + pd.Timedelta(days=1))
    month_rest = remaining_kwh(now_ts, next_month)
    days_hist = (df.index.max() - df.index.min()).total_seconds() / 86400 if len(df) > 1 else 0.0
    covers_month = df.index.min() <= month_start + pd.Timedelta(hours=1)

    def money(v: float) -> float | None:
        return _f(v * price) if price is not None else None

    return {
        "today": {"so_far": _f(today_so_far), "forecast": _f(today_so_far + today_rest), "cost": money(today_so_far + today_rest)},
        "month": {
            "so_far": _f(month_so_far),
            "forecast": _f(month_so_far + month_rest),
            "cost": money(month_so_far + month_rest),
            # Historia zaczyna się w trakcie miesiąca → „dotychczas” jest zaniżone.
            "partial_history": not covers_month,
        },
        "history_days": _f(days_hist),
        # Mniej niż tydzień danych = prognoza orientacyjna.
        "confidence": "high" if days_hist >= 21 else "medium" if days_hist >= 7 else "low",
        "method": "hour-of-week profile (28 days)",
    }


def anomalies(df: pd.DataFrame, start: datetime, key: str = "power", max_items: int = 20) -> list[dict]:
    """Nietypowo wysokie zużycie: punkt wyraźnie powyżej mediany dla tej godziny doby."""
    if key not in df.columns:
        return []
    s = df[key].dropna()
    if s.empty or (s.index.max() - s.index.min()) < pd.Timedelta(days=3):
        return []  # za mało historii na wiarygodny „normalny” poziom
    by_hour = s.groupby(s.index.hour)
    median = by_hour.median()
    mad = by_hour.apply(lambda x: float(np.median(np.abs(x - np.median(x)))))
    win = s[s.index >= pd.Timestamp(start)]
    if win.empty:
        return []
    exp = win.index.hour.map(median).to_numpy(dtype=float)
    spread = win.index.hour.map(mad).to_numpy(dtype=float)
    threshold = np.maximum.reduce([3 * 1.4826 * spread, 0.6 * exp, np.full_like(exp, 150.0)])
    flagged = (win.to_numpy() - exp) > threshold

    episodes: list[dict] = []
    current: dict | None = None
    gap = pd.Timedelta(minutes=20)
    for (ts, value), is_bad, expected in zip(win.items(), flagged, exp):
        if not is_bad:
            continue
        if current and ts - pd.Timestamp(current["end"]) <= gap:
            current["end"] = ts.isoformat()
            if value > current["peak"]:
                current["peak"] = _f(value)
            continue
        current = {"start": ts.isoformat(), "end": ts.isoformat(), "peak": _f(value), "expected": _f(expected), "kind": "high"}
        episodes.append(current)
    return episodes[-max_items:]


def charts(device_type: str, state: dict, df: pd.DataFrame, now: datetime, range_key: str) -> dict:
    """Komplet danych do ekranu szczegółów urządzenia — jedno wywołanie."""
    span, bucket = RANGES.get(range_key, RANGES["24h"])
    start = now - span
    win = window(df, start, now)
    keys = DEFAULT_KEYS.get(device_type, ["value"])
    price = state.get("pricePerUnit") if isinstance(state.get("pricePerUnit"), (int, float)) else None
    days = {"24h": 7, "7d": 7, "30d": 30}.get(range_key, 7)

    out: dict[str, Any] = {
        "range": range_key,
        "bucket_minutes": bucket,
        "from": pd.Timestamp(start).isoformat(),
        "to": pd.Timestamp(now).isoformat(),
        "series": series(win, start, bucket, keys),
        "stats": {k: stats(win, k) for k in keys if stats(win, k) is not None},
        "currency": state.get("currency"),
    }
    if device_type == "energy_meter":
        out["used"] = _f(used(win["energy"])) if "energy" in win.columns else None
        out["phases"] = series(win, start, bucket, PHASE_KEYS)
        out["daily"] = daily_usage(df, "energy", days, now, price)
        out["profile"] = hourly_profile(df[df.index >= pd.Timestamp(now - timedelta(days=28))])
        out["forecast"] = forecast(df, now, price)
        out["anomalies"] = anomalies(df, start)
    elif device_type == "counter":
        out["used"] = _f(used(win["value"])) if "value" in win.columns else None
        out["daily"] = daily_usage(df, "value", days, now, price)
    elif device_type in ("thermometer", "humidity"):
        key = "temperature" if "temperature" in df.columns else "humidity"
        out["daily_range"] = daily_range(df, key, days, now)
    return out


def history_needed(device_type: str, range_key: str) -> timedelta:
    """Ile historii pobrać: zakres wykresu + dni do zużycia dziennego/prognozy."""
    span, _ = RANGES.get(range_key, RANGES["24h"])
    if device_type == "energy_meter":
        return max(span, timedelta(days=31)) + timedelta(days=1)
    return max(span, timedelta(days=30 if range_key == "30d" else 7)) + timedelta(days=1)
