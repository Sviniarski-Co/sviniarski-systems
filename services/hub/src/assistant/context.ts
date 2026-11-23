/**
 * Kontekst domu dla modelu — z minimalizacją danych:
 *  - tylko bieżący dom, tylko nazwy i stany urządzeń, pokoi i scen,
 *  - zamiast identyfikatorów z bazy krótkie aliasy (d1, r1, s1),
 *  - żadnych e-maili, imion domowników, tokenów ani adresów.
 */

export interface HomeSnapshot {
  devices: Array<{
    id: string;
    name: string;
    type: string;
    online: boolean;
    room_id: string | null;
    state: Record<string, unknown>;
  }>;
  rooms: Array<{ id: string; name: string }>;
  scenes: Array<{ id: string; name: string }>;
}

export interface AliasMaps {
  devices: Map<string, string>; // alias -> id
  rooms: Map<string, string>;
  scenes: Map<string, string>;
}

function describeState(type: string, s: Record<string, unknown>): string {
  const parts: string[] = [];
  if (typeof s.on === 'boolean') parts.push(s.on ? 'on' : 'off');
  if (typeof s.brightness === 'number') parts.push(`brightness ${s.brightness}%`);
  if (typeof s.position === 'number') parts.push(`open ${s.position}%`);
  if (typeof s.closed === 'boolean') parts.push(s.closed ? 'closed' : 'open');
  if (typeof s.temperature === 'number') parts.push(`${s.temperature} °C`);
  if (typeof s.humidity === 'number') parts.push(`humidity ${s.humidity}%`);
  if (typeof s.power === 'number') parts.push(`power ${Math.round(s.power)} W`);
  return parts.join(', ') || (type === 'sensor' ? 'no data' : 'unknown');
}

/** Opisowe typy — model lepiej rozumie „dimmable light” niż „dimmer”. */
const TYPE_LABEL: Record<string, string> = {
  light: 'light (on/off)',
  dimmer: 'dimmable light (on/off, brightness)',
  switch: 'switch (on/off)',
  socket: 'power socket (on/off)',
  roller_shutter: 'roller blind (position 0-100, 100 = open)',
  gate: 'gate (open_close)',
  thermometer: 'thermometer (read only)',
  humidity: 'humidity sensor (read only)',
  energy_meter: 'energy meter (read only)',
  sensor: 'sensor (read only)',
};

/** Usuwa znaki, które mogłyby udawać strukturę promptu (nowe linie, „|”). */
const clean = (v: string) => v.replace(/[\r\n|]+/g, ' ').trim().slice(0, 60);

export function buildContext(home: HomeSnapshot): { text: string; aliases: AliasMaps } {
  const aliases: AliasMaps = { devices: new Map(), rooms: new Map(), scenes: new Map() };
  const roomAlias = new Map<string, string>();
  const roomName = new Map(home.rooms.map((r) => [r.id, clean(r.name)]));

  const roomLines = home.rooms.map((r, i) => {
    const a = `r${i + 1}`;
    aliases.rooms.set(a, r.id);
    roomAlias.set(r.id, a);
    return `${a} | ${clean(r.name)}`;
  });

  const deviceLines = home.devices.map((d, i) => {
    const a = `d${i + 1}`;
    aliases.devices.set(a, d.id);
    const room = d.room_id && roomAlias.has(d.room_id)
      ? `${roomName.get(d.room_id)} (${roomAlias.get(d.room_id)})`
      : 'no room';
    const status = d.online ? describeState(d.type, d.state ?? {}) : 'offline';
    return `${a} | ${clean(d.name)} | ${TYPE_LABEL[d.type] ?? d.type} | room: ${room} | ${status}`;
  });

  const sceneLines = home.scenes.map((s, i) => {
    const a = `s${i + 1}`;
    aliases.scenes.set(a, s.id);
    return `${a} | ${clean(s.name)}`;
  });

  const text = [
    'ROOMS (alias | name):',
    ...(roomLines.length ? roomLines : ['(none)']),
    '',
    'DEVICES (alias | name | type | room | current state):',
    ...(deviceLines.length ? deviceLines : ['(none)']),
    '',
    'SCENES (alias | name):',
    ...(sceneLines.length ? sceneLines : ['(none)']),
  ].join('\n');

  return { text, aliases };
}
