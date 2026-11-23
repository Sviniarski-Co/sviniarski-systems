"""Odczyt danych z Supabase (PostgREST) — historia próbek i opis urządzenia."""

from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime
from typing import Any, Protocol

import httpx
import pandas as pd

PAGE = 1000  # Supabase domyślnie zwraca maks. 1000 wierszy na żądanie


@dataclass(frozen=True)
class DeviceInfo:
    id: str
    home_id: str
    name: str
    type: str
    state: dict[str, Any]


class SampleSource(Protocol):
    async def device(self, device_id: str) -> DeviceInfo | None: ...
    async def samples(self, device_id: str, start: datetime, end: datetime) -> pd.DataFrame: ...


def samples_frame(rows: list[dict[str, Any]], tz: str) -> pd.DataFrame:
    """Wiersze {ts, values{...}} → tabela: indeks = czas lokalny, kolumny = klucze."""
    if not rows:
        return pd.DataFrame(index=pd.DatetimeIndex([], tz=tz))
    df = pd.json_normalize([r["values"] for r in rows])
    df.index = pd.to_datetime([r["ts"] for r in rows], utc=True).tz_convert(tz)
    df = df.apply(pd.to_numeric, errors="coerce")
    return df.sort_index()


class SupabaseSource:
    def __init__(self, url: str, key: str, tz: str, client: httpx.AsyncClient | None = None):
        self._base = url.rstrip("/") + "/rest/v1"
        self._headers = {"apikey": key, "Authorization": f"Bearer {key}"}
        self._tz = tz
        self._client = client or httpx.AsyncClient(timeout=20)

    async def device(self, device_id: str) -> DeviceInfo | None:
        r = await self._client.get(
            f"{self._base}/devices",
            params={"id": f"eq.{device_id}", "select": "id,home_id,name,type,state"},
            headers=self._headers,
        )
        r.raise_for_status()
        rows = r.json()
        if not rows:
            return None
        d = rows[0]
        return DeviceInfo(d["id"], d["home_id"], d["name"], d["type"], d.get("state") or {})

    async def samples(self, device_id: str, start: datetime, end: datetime) -> pd.DataFrame:
        rows: list[dict[str, Any]] = []
        offset = 0
        while True:
            r = await self._client.get(
                f"{self._base}/device_samples",
                params=[
                    ("select", "ts,values"),
                    ("device_id", f"eq.{device_id}"),
                    ("ts", f"gte.{start.isoformat()}"),
                    ("ts", f"lt.{end.isoformat()}"),
                    ("order", "ts.asc"),
                    ("limit", str(PAGE)),
                    ("offset", str(offset)),
                ],
                headers=self._headers,
            )
            r.raise_for_status()
            page = r.json()
            rows.extend(page)
            if len(page) < PAGE:
                break
            offset += PAGE
        return samples_frame(rows, self._tz)
