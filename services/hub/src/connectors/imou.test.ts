import { test } from 'node:test';
import assert from 'node:assert/strict';
import { assignedCameras, ImouClient, ImouError, imouOAuthToken, imouSign, mapImouChannel, pickHls } from './imou.ts';

test('podpis zgodny z przykładem z dokumentacji Imou', () => {
  // https://open.imoulife.com/book/05-api/01.conventions/02.sign.html
  assert.equal(
    imouSign('test123456789test123456789', 1706511734, 'f5a1ae2d-c09c-4d39-a744-83a5c2c653c2'),
    'xjhCQBoJ9hRDsCjyDcHjtDNzRZ3ZJezcawsfWeiaoxU=',
  );
});

test('OAuth klienta: wymiana kodu (Basic AK:SK, formularz) i token Ot_', async () => {
  let seen: { url: string; auth: string; body: string } | undefined;
  const fakeFetch = (async (url: string, init?: RequestInit) => {
    seen = { url, auth: (init?.headers as Record<string, string>).authorization, body: String(init?.body) };
    return Response.json({ access_token: 'Ot_abc', refresh_token: 'r1', expires_in: 7200, token_type: 'bearer' });
  }) as typeof fetch;
  const t = await imouOAuthToken('AK', 'SK', { grant_type: 'authorization_code', code: 'xyz' }, 'https://openapi-test', fakeFetch);
  assert.equal(t.accessToken, 'Ot_abc');
  assert.equal(t.refreshToken, 'r1');
  assert.equal(t.extra?.mode, 'oauth');
  assert.equal(seen?.url, 'https://openapi-test/openapi/oauthTokenV2');
  assert.equal(seen?.auth, `Basic ${Buffer.from('AK:SK').toString('base64')}`);
  assert.equal(seen?.body, 'grant_type=authorization_code&code=xyz');

  const bad = (async () => Response.json({ error: 'invalid_request' }, { status: 400 })) as unknown as typeof fetch;
  await assert.rejects(() => imouOAuthToken('AK', 'SK', { grant_type: 'authorization_code', code: 'x' }, 'https://h', bad), (e) => e instanceof ImouError && e.code === 'invalid_request');
});

test('kamera dwuobiektywowa: nazwy z nazwą kamery, numer kanału liczbą lub tekstem', async () => {
  const dev = {
    deviceId: 'D0F7',
    deviceName: 'Przód',
    deviceStatus: 'online',
    channelList: [
      { channelId: 0 as unknown as string, channelName: 'PT Lens', channelStatus: 'online' },
      { channelId: 1 as unknown as string, channelName: 'Fixed Lens', channelStatus: 'online' },
    ],
  };
  const fakeFetch = (async (url: string) => {
    if (url.endsWith('/accessToken')) return Response.json({ result: { code: '0', data: { accessToken: 'At_1', expireTime: 259200 } } });
    if (url.includes('device.detail.page')) return Response.json({ result: { code: '0', data: { deviceList: [dev] } } });
    return Response.json({ result: { code: '0', data: { deviceList: [dev] } } });
  }) as typeof fetch;
  const client = new ImouClient('app-dual', 's', 'https://t', fakeFetch);
  const list = await client.listCameras();
  assert.deepEqual(list.map((c) => [c.name, c.channelId]), [['Przód – PT Lens', '0'], ['Przód – Fixed Lens', '1']]);
  // Zapis przypisania: kanał „1” jako tekst musi pasować do liczby 1 od Imou.
  const chosen = await client.channels([{ deviceId: 'D0F7', channelId: '1' }]);
  assert.deepEqual(chosen.map((d) => [d.externalId, d.name]), [['D0F7:1', 'Przód – Fixed Lens']]);
});

test('HLS: wybór jakości i adresu HTTPS', () => {
  const streams = [
    { streamId: 0, hls: 'http://cdn/live/a/0.m3u8' },
    { streamId: 0, hls: 'https://cdn/live/a/0.m3u8?proto=https' },
    { streamId: 1, hls: 'http://cdn/live/a/1.m3u8', coverUrl: 'https://cdn/c.jpg' },
  ];
  // HD najpierw; zapasowo SD (bez duplikatu tego samego adresu HD).
  assert.deepEqual(pickHls(streams, 0), {
    hls: 'https://cdn/live/a/0.m3u8?proto=https',
    cover: undefined,
    alts: ['https://cdn/live/a/1.m3u8?proto=https'],
  });
  // SD bez wariantu HTTPS → ten sam adres po HTTPS z ?proto=https
  assert.deepEqual(pickHls(streams.slice(2), 1), { hls: 'https://cdn/live/a/1.m3u8?proto=https', cover: 'https://cdn/c.jpg', alts: [] });
  assert.equal(pickHls([], 1), null);
});

test('kanał kamery → urządzenie „camera”', () => {
  const d = mapImouChannel(
    { deviceId: 'ABC123', deviceName: 'Rejestrator', deviceModel: 'NVR', deviceStatus: 'online' },
    { channelId: '2', channelName: 'Wjazd', channelStatus: 'offline' },
  );
  assert.equal(d.externalId, 'ABC123:2');
  assert.equal(d.name, 'Rejestrator – Wjazd');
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
