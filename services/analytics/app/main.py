"""Sviniarski Analytics — API wewnętrzne (wywołuje je tylko Hub)."""

from __future__ import annotations

import hmac
import time
from datetime import datetime
from typing import Annotated, Literal
from zoneinfo import ZoneInfo

import pandas as pd
from fastapi import Depends, FastAPI, Header, HTTPException, Query

from .analytics import charts, forecast, history_needed
from .config import Settings, get_settings
from .data import SampleSource, SupabaseSource

app = FastAPI(
    title="Sviniarski Analytics",
    description="Dane do wykresów, prognozy zużycia i anomalie. Usługa wewnętrzna — dostęp tylko przez Hub.",
    version="0.1.0",
)

_source: SampleSource | None = None
# Krótki cache próbek: przełączanie zakresów 24 h / 7 dni / 30 dni nie pobiera danych ponownie.
_cache: dict[tuple[str, int], tuple[float, pd.DataFrame]] = {}
CACHE_TTL = 120.0


def get_source(settings: Annotated[Settings, Depends(get_settings)]) -> SampleSource:
    global _source
    if _source is None:
        if not settings.supabase_url or not settings.supabase_secret_key:
            raise HTTPException(503, "analytics_not_configured")
        _source = SupabaseSource(settings.supabase_url, settings.supabase_secret_key, settings.timezone)
    return _source


def require_internal(
    settings: Annotated[Settings, Depends(get_settings)],
    x_internal_token: Annotated[str | None, Header()] = None,
) -> None:
    """Tylko Hub zna token. Brak tokenu w konfiguracji = wszystko odrzucamy."""
    if not settings.analytics_token or not x_internal_token or not hmac.compare_digest(
        settings.analytics_token, x_internal_token
    ):
        raise HTTPException(401, "unauthorized")


async def load(source: SampleSource, device_id: str, days: float, tz: str) -> pd.DataFrame:
    key = (device_id, int(days))
    hit = _cache.get(key)
    if hit and time.monotonic() - hit[0] < CACHE_TTL:
        return hit[1]
    now = datetime.now(ZoneInfo(tz))
    df = await source.samples(device_id, now - pd.Timedelta(days=days), now + pd.Timedelta(minutes=1))
    _cache[key] = (time.monotonic(), df)
    return df


@app.get("/health")
def health(settings: Annotated[Settings, Depends(get_settings)]) -> dict:
    return {"status": "ok", "configured": bool(settings.supabase_url and settings.supabase_secret_key and settings.analytics_token)}


@app.get("/v1/devices/{device_id}/charts", dependencies=[Depends(require_internal)])
async def device_charts(
    device_id: str,
    source: Annotated[SampleSource, Depends(get_source)],
    settings: Annotated[Settings, Depends(get_settings)],
    range: Annotated[Literal["24h", "7d", "30d"], Query()] = "24h",
) -> dict:
    device = await source.device(device_id)
    if device is None:
        raise HTTPException(404, "device_not_found")
    need = history_needed(device.type, range)
    df = await load(source, device_id, need.total_seconds() / 86400, settings.timezone)
    now = datetime.now(ZoneInfo(settings.timezone))
    return {"device": {"id": device.id, "type": device.type, "name": device.name}, **charts(device.type, device.state, df, now, range)}


@app.get("/v1/devices/{device_id}/forecast", dependencies=[Depends(require_internal)])
async def device_forecast(
    device_id: str,
    source: Annotated[SampleSource, Depends(get_source)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> dict:
    device = await source.device(device_id)
    if device is None:
        raise HTTPException(404, "device_not_found")
    df = await load(source, device_id, 32, settings.timezone)
    now = datetime.now(ZoneInfo(settings.timezone))
    price = device.state.get("pricePerUnit")
    return {"forecast": forecast(df, now, price if isinstance(price, (int, float)) else None), "currency": device.state.get("currency")}
