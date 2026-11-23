from datetime import datetime, timedelta

import numpy as np
import pandas as pd
from fastapi.testclient import TestClient

from app import main
from app.config import Settings, get_settings
from app.data import DeviceInfo


class FakeSource:
    async def device(self, device_id):
        if device_id != "m1":
            return None
        return DeviceInfo("m1", "h1", "Licznik", "energy_meter", {"pricePerUnit": 1.0, "currency": "PLN"})

    async def samples(self, device_id, start, end):
        idx = pd.date_range(start, end, freq="15min", inclusive="left")
        power = np.full(len(idx), 800.0)
        return pd.DataFrame({"power": power, "energy": 100 + np.cumsum(power / 4 / 1000)}, index=idx)


def client(token: str = "secret") -> TestClient:
    main._cache.clear()
    main.app.dependency_overrides[get_settings] = lambda: Settings(analytics_token=token, supabase_url="x", supabase_secret_key="y")
    main.app.dependency_overrides[main.get_source] = lambda: FakeSource()
    return TestClient(main.app)


def test_requires_internal_token():
    c = client()
    assert c.get("/v1/devices/m1/charts").status_code == 401
    assert c.get("/v1/devices/m1/charts", headers={"x-internal-token": "wrong"}).status_code == 401


def test_empty_server_token_rejects_everything():
    c = client(token="")
    assert c.get("/v1/devices/m1/charts", headers={"x-internal-token": ""}).status_code == 401


def test_charts_ok_and_validates_range():
    c = client()
    h = {"x-internal-token": "secret"}
    r = c.get("/v1/devices/m1/charts?range=7d", headers=h)
    assert r.status_code == 200
    body = r.json()
    assert body["device"]["type"] == "energy_meter"
    assert body["series"]["power"][0]["avg"] == 800
    assert body["forecast"]["month"]["forecast"] > 0
    assert c.get("/v1/devices/m1/charts?range=1y", headers=h).status_code == 422
    assert c.get("/v1/devices/nope/charts", headers=h).status_code == 404
