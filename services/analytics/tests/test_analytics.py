from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

import numpy as np
import pandas as pd

from app.analytics import anomalies, charts, daily_range, daily_usage, forecast, hourly_profile, series, used
from app.data import samples_frame

TZ = "Europe/Warsaw"
NOW = datetime(2026, 11, 23, 18, 0, tzinfo=ZoneInfo(TZ))


def meter_frame(days: int = 14, step_min: int = 5, spike_at: datetime | None = None) -> pd.DataFrame:
    """Licznik: 500 W w nocy, 1500 W wieczorem; energia narasta zgodnie z mocą."""
    idx = pd.date_range(NOW - timedelta(days=days), NOW, freq=f"{step_min}min", inclusive="left")
    power = np.where((idx.hour >= 17) & (idx.hour < 22), 1500.0, 500.0)
    if spike_at is not None:
        power = np.where((idx >= spike_at) & (idx < spike_at + timedelta(minutes=30)), 4000.0, power)
    energy = 1000 + np.cumsum(power * step_min / 60 / 1000)
    return pd.DataFrame({"power": power, "energy": energy, "power1": power / 2}, index=idx)


def test_samples_frame_converts_to_local_time():
    df = samples_frame([{"ts": "2026-11-23T10:00:00+00:00", "values": {"power": 100, "energy": 5}}], TZ)
    assert str(df.index.tz) == TZ
    assert df.index[0].hour == 11  # UTC+1 w listopadzie
    assert df.iloc[0]["power"] == 100


def test_used_ignores_meter_reset():
    s = pd.Series([10.0, 12.0, 0.5, 1.5])
    assert used(s) == 2.0 + 1.0


def test_series_buckets():
    df = meter_frame(days=1)
    out = series(df, NOW - timedelta(hours=24), 60, ["power", "missing"])
    assert "missing" not in out
    assert len(out["power"]) == 24
    evening = [p for p in out["power"] if p["t"].startswith("2026-11-22T18")][0]
    assert evening["avg"] == 1500 and evening["min"] == 1500


def test_daily_usage_and_cost():
    df = meter_frame(days=8)
    days = daily_usage(df, "energy", 7, NOW, price=1.2)
    assert len(days) == 7
    full = days[-2]  # wczoraj: 19 h × 0,5 kW + 5 h × 1,5 kW = 17 kWh
    assert abs(full["value"] - 17.0) < 0.2
    assert abs(full["cost"] - 17.0 * 1.2) < 0.3
    assert days[-1]["partial"] is True and full["partial"] is False


def test_hourly_profile():
    p = hourly_profile(meter_frame(days=14))
    assert p["weekday"][19] == 1500 and p["weekday"][3] == 500
    assert p["weekend"][19] == 1500


def test_forecast_today_and_month():
    df = meter_frame(days=30)
    f = forecast(df, NOW, price=1.0)
    # dziś: 17:00–18:00 już minęło; zostaje 18–22 (4 h × 1,5) + 22–24 (2 h × 0,5) = 7 kWh
    assert abs(f["today"]["forecast"] - f["today"]["so_far"] - 7.0) < 0.2
    assert f["month"]["forecast"] > f["month"]["so_far"]
    assert f["confidence"] == "high"
    assert f["month"]["partial_history"] is False


def test_anomaly_detected_and_grouped():
    spike = NOW - timedelta(hours=10)  # 08:00, normalnie 500 W
    df = meter_frame(days=14, spike_at=spike)
    found = anomalies(df, NOW - timedelta(hours=24))
    assert len(found) == 1
    assert found[0]["peak"] == 4000 and found[0]["expected"] == 500


def test_no_anomalies_without_enough_history():
    assert anomalies(meter_frame(days=2), NOW - timedelta(hours=24)) == []


def test_daily_range_temperature():
    idx = pd.date_range(NOW - timedelta(days=3), NOW, freq="1h", inclusive="left")
    df = pd.DataFrame({"temperature": 5 + 3 * np.sin(np.arange(len(idx)) / 24 * 2 * np.pi)}, index=idx)
    d = daily_range(df, "temperature", 3, NOW)
    assert all(r["min"] <= r["avg"] <= r["max"] for r in d)


def test_charts_meter_bundle():
    out = charts("energy_meter", {"pricePerUnit": 1.2, "currency": "PLN"}, meter_frame(days=31), NOW, "7d")
    assert set(out) >= {"series", "stats", "used", "phases", "daily", "profile", "forecast", "anomalies"}
    assert out["currency"] == "PLN"
    assert "power1" in out["phases"]
    assert out["stats"]["power"]["max"] == 1500


def test_charts_thermometer_bundle():
    idx = pd.date_range(NOW - timedelta(days=7), NOW, freq="15min", inclusive="left")
    df = pd.DataFrame({"temperature": 6.0, "humidity": 80.0}, index=idx)
    out = charts("thermometer", {}, df, NOW, "24h")
    assert set(out["series"]) == {"temperature", "humidity"}
    assert len(out["daily_range"]) == 7
    assert "forecast" not in out


def test_backtest_on_regular_pattern_is_accurate():
    from app.backtest import backtest

    result = backtest(meter_frame(days=35), days=5)
    assert result["metrics"]["days_evaluated"] == 5
    assert result["metrics"]["mape_pct"] < 2  # regularny wzorzec → prognoza prawie dokładna


def test_meter_glitch_is_ignored():
    df = meter_frame(days=3)
    df.loc[df.index[100]:, "energy"] += 1500  # skok o 1500 kWh w jednej próbce
    assert used(df["energy"]) < 60
    assert all(d["value"] < 30 for d in daily_usage(df, "energy", 3, NOW, None))
