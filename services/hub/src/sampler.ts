import type { FastifyBaseLogger } from 'fastify';
import type { Store } from './store.ts';

/**
 * Historia odczytów. Supla nie udostępnia historii liczników energii,
 * więc Hub sam zapisuje próbki co `intervalMs` (domyślnie 5 min).
 */

export const SAMPLED_TYPES = ['energy_meter', 'counter', 'thermometer', 'humidity', 'sensor'];

const n = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) ? v : undefined);

/** Wartości liczbowe do zapisania dla danego typu urządzenia. */
export function sampleValues(type: string, state: Record<string, unknown>): Record<string, number> | null {
  const out: Record<string, number> = {};
  const put = (k: string, v: unknown) => {
    const x = n(v);
    if (x !== undefined) out[k] = x;
  };
  switch (type) {
    case 'energy_meter': {
      put('power', state.power);
      put('energy', state.energy);
      put('energyReverse', state.energyReverse);
      put('cost', state.cost);
      const phases = Array.isArray(state.phases) ? (state.phases as Array<Record<string, unknown>>) : [];
      phases.forEach((p, i) => {
        put(`voltage${i + 1}`, p.voltage);
        put(`current${i + 1}`, p.current);
        put(`power${i + 1}`, p.power);
      });
      break;
    }
    case 'counter':
      put('value', state.value);
      put('counter', state.counter);
      put('cost', state.cost);
      break;
    case 'thermometer':
    case 'humidity':
      put('temperature', state.temperature);
      put('humidity', state.humidity);
      break;
    case 'sensor':
      put('value', state.value);
      break;
  }
  return Object.keys(out).length ? out : null;
}

/** Losowy spacer dla licznika demo — żeby wykres „żył”. */
export function demoMeterStep(state: Record<string, unknown>, minutes: number, rnd = Math.random) {
  const hour = new Date().getHours();
  const base = hour >= 17 && hour <= 22 ? 1800 : hour >= 0 && hour < 6 ? 400 : 900;
  const power = Math.max(150, Math.round(base + (rnd() - 0.5) * 600));
  const phases = Array.isArray(state.phases) ? (state.phases as Array<Record<string, number>>) : [];
  const share = [0.45, 0.3, 0.25];
  const kwh = (power / 1000) * (minutes / 60);
  return {
    ...state,
    power,
    energy: Math.round(((n(state.energy) ?? 0) + kwh) * 1000) / 1000,
    cost: Math.round(((n(state.cost) ?? 0) + kwh * (n(state.pricePerUnit) ?? 1)) * 100) / 100,
    phases: phases.map((p, i) => {
      const pw = Math.round(power * (share[i] ?? 0.33));
      const voltage = Math.round((230 + (rnd() - 0.5) * 4) * 10) / 10;
      return {
        ...p,
        power: pw,
        voltage,
        current: Math.round((pw / voltage) * 100) / 100,
        energy: Math.round(((p.energy ?? 0) + kwh * (share[i] ?? 0.33)) * 1000) / 1000,
      };
    }),
  };
}

/** 7 dni wstecz próbek demo (co 15 min) — wykresy od razu po połączeniu. */
export function demoBackfill(type: string, state: Record<string, unknown>, now = Date.now()) {
  const rows: Array<{ ts: string; values: Record<string, number> }> = [];
  const step = 15 * 60_000;
  let energy = (n(state.energy) ?? 10_000) - 7 * 24 * 12; // ~12 kWh/dzień wstecz
  for (let t = now - 7 * 24 * 3_600_000; t < now; t += step) {
    const d = new Date(t);
    const h = d.getHours() + d.getMinutes() / 60;
    if (type === 'energy_meter') {
      const evening = Math.exp(-((h - 19.5) ** 2) / 6) * 1500;
      const morning = Math.exp(-((h - 7.5) ** 2) / 2) * 800;
      const power = Math.round(350 + evening + morning + Math.random() * 250);
      energy += (power / 1000) * 0.25;
      rows.push({ ts: d.toISOString(), values: { power, energy: Math.round(energy * 1000) / 1000 } });
    } else if (type === 'thermometer') {
      const temperature = Math.round((4 + 5 * Math.sin(((h - 9) / 24) * 2 * Math.PI) + Math.random()) * 10) / 10;
      const humidity = Math.round(80 - 10 * Math.sin(((h - 9) / 24) * 2 * Math.PI) + Math.random() * 3);
      rows.push({ ts: d.toISOString(), values: { temperature, humidity } });
    }
  }
  // Historia demo kończy się dokładnie na bieżącym stanie licznika — bez skoku
  // między wygenerowaną historią a odczytami na żywo.
  const current = n(state.energy);
  const last = rows.at(-1)?.values.energy;
  if (type === 'energy_meter' && current !== undefined && last !== undefined) {
    const shift = current - last;
    for (const r of rows) r.values.energy = Math.round((r.values.energy + shift) * 1000) / 1000;
  }
  return rows;
}

export class Sampler {
  private timer?: NodeJS.Timeout;

  constructor(
    private readonly store: Store,
    private readonly log: FastifyBaseLogger,
    private readonly intervalMs = 5 * 60_000,
  ) {}

  start() {
    const tick = () => this.sampleAll().catch((e) => this.log.error({ err: e }, 'sampling failed'));
    void tick();
    this.timer = setInterval(tick, this.intervalMs);
  }

  stop() {
    clearInterval(this.timer);
  }

  async sampleAll() {
    const devices = await this.store.sampleTargets(SAMPLED_TYPES);
    const rows: Array<{ device_id: string; home_id: string; values: Record<string, number> }> = [];
    for (const d of devices) {
      if (!d.online) continue;
      let state = d.state ?? {};
      if (d.provider === 'demo' && d.type === 'energy_meter') {
        state = demoMeterStep(state, this.intervalMs / 60_000);
        await this.store.updateDeviceState(d.id, state);
      }
      const values = sampleValues(d.type, state);
      if (values) rows.push({ device_id: d.id, home_id: d.home_id, values });
    }
    if (rows.length) await this.store.insertSamples(rows);
    await this.store.pruneEvents();
  }
}
