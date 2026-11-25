import { test } from 'node:test';
import assert from 'node:assert/strict';
import { assignedCameras, ImouClient, ImouError, imouSign, mapImouChannel } from './imou.ts';

test('podpis zgodny z przykładem z dokumentacji Imou', () => {
  // https://open.imoulife.com/book/05-api/01.conventions/02.sign.html
  assert.equal(
    imouSign('test123456789test123456789', 1706511734, 'f5a1ae2d-c09c-4d39-a744-83a5c2c653c2'),
    'xjhCQBoJ9hRDsCjyDcHjtDNzRZ3ZJezcawsfWeiaoxU=',
  );
});

test('kanał kamery → urządzenie „camera”', () => {
  const d = mapImouChannel(
    { deviceId: 'ABC123', deviceName: 'Rejestrator', deviceModel: 'NVR', deviceStatus: 'online' },
    { channelId: '2', channelName: 'Wjazd', channelStatus: 'offline' },
  );
  assert.equal(d.externalId, 'ABC123:2');
  assert.equal(d.name, 'Wjazd');
  assert.equal(d.type, 'camera');
  assert.equal(d.online, false);
});

test('przypisane kamery: tylko poprawne wpisy', () => {
  assert.deepEqual(
    assignedCameras({ accessToken: 'imou', extra: { cameras: [{ deviceId: 'A', channelId: '1' }, { deviceId: 'B' }, { x: 1 }, 'zle'] } }),
    [{ deviceId: 'A', channelId: '1' }, { deviceId: 'B', channelId: '0' }],
  );
});

test('klient: token, ponowienie przy wygasłym tokenie, zdjęcie', async () => {
  const calls: Array<{ url: string; body: Record<string, unknown> }> = [];
  let snapAttempts = 0;
  const fakeFetch = (async (url: string, init?: RequestInit) => {
    const body = JSON.parse(String(init?.body ?? '{}'));
    calls.push({ url, body });
    const ok = (data: unknown) => Response.json({ result: { code: '0', data }, id: body.id });
    if (url.endsWith('/accessToken')) return ok({ accessToken: `At_${calls.length}`, expireTime: 259200 });
    if (url.endsWith('/setDeviceSnapEnhanced')) {
      snapAttempts++;
      if (snapAttempts === 1) return Response.json({ result: { code: 'TK1002', msg: 'token expired' } });
      return ok({ url: 'https://storage/snap.jpg' });
    }
    return Response.json({ result: { code: 'OP1009', msg: 'no permission' } });
  }) as typeof fetch;

  const client = new ImouClient('app-test-1', 'secret', 'https://openapi-test', fakeFetch);
  assert.equal(await client.snapshotUrl('DEV', '0'), 'https://storage/snap.jpg');
  // token → zdjęcie (TK1002) → nowy token → zdjęcie
  assert.deepEqual(calls.map((c) => c.url.split('/openapi/')[1]), ['accessToken', 'setDeviceSnapEnhanced', 'accessToken', 'setDeviceSnapEnhanced']);
  const sys = calls[0].body.system as Record<string, unknown>;
  assert.equal(sys.appId, 'app-test-1');
  assert.equal(typeof sys.sign, 'string');
  assert.equal((calls[3].body.params as Record<string, unknown>).deviceId, 'DEV');

  await assert.rejects(() => client.listCameras(), (e) => e instanceof ImouError && e.code === 'OP1009');
});
