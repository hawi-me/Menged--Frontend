// Backend client for the REST API in the backend plan. Falls back to a demo backend when API_BASE_URL is empty.
import { haversine } from './geo.js';

export class Backend {
  constructor(base) { this.base = base.replace(/\/$/, ''); }
  async req(method, path, body) {
    const res = await fetch(this.base + path, { method, headers: { 'content-type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body) });
    if (!res.ok) throw new Error(`${method} ${path} -> ${res.status}`);
    return res.status === 204 ? null : res.json();
  }
  // Payload shapes are assumptions until the backend plan is final; adjust here only.
  registerDevice(chat) { return this.req('POST', '/v1/devices', { channel: 'telegram', external_id: String(chat.id), language: chat.lang, voice: chat.voice }); }
  searchPlaces(q, near) { return this.req('GET', `/v1/places/search?q=${encodeURIComponent(q)}${near ? `&latitude=${near.lat}&longitude=${near.lng}` : ''}&limit=3`); }
  createTrip(chat) { return this.req('POST', '/v1/trips', { channel: 'telegram', external_id: String(chat.id), from: chat.from, to: chat.to, language: chat.lang, voice: chat.voice }); }
  sendLocations(id, pts) { return this.req('POST', `/v1/trips/${id}/locations`, { locations: pts }); }
  messages(id, after) { return this.req('GET', `/v1/trips/${id}/messages${after ? `?after=${after}` : ''}`); }
  nearby(lat, lng) { return this.req('GET', `/v1/places/nearby?latitude=${lat}&longitude=${lng}&category=restaurant&limit=5`); }
  status(id) { return this.req('GET', `/v1/trips/${id}`); }
  endTrip(id) { return this.req('POST', `/v1/trips/${id}/end`); }
}

// ---- Demo backend: a few Addis Ababa places, straight-line guidance. For hackathon demos only. ----
const PLACES = [
  { name: 'Meskel Square', lat: 9.0107, lng: 38.7612 },
  { name: 'Bole Medhanialem', lat: 8.9961, lng: 38.7846 },
  { name: 'Piazza', lat: 9.0356, lng: 38.7506 },
  { name: 'Mexico Square', lat: 9.0100, lng: 38.7435 },
  { name: 'Bole Airport', lat: 8.9806, lng: 38.7993 },
  { name: 'Stadium', lat: 9.0123, lng: 38.7578 },
];
const RESTAURANTS = [
  ['Yod Abyssinia', 8.9990, 38.7810], ['Kategna', 9.0060, 38.7700], ['Lucy Lounge', 8.9975, 38.7830],
  ['Tomoca Cafe', 9.0300, 38.7500], ['Totot', 9.0120, 38.7560], ['Dashen Kitchen', 8.9950, 38.7900],
].map(([name, lat, lng]) => ({ name, lat, lng }));
const MIN_PER_KM = 3;

export class DemoBackend {
  constructor() { this.trips = new Map(); this.n = 0; }
  async registerDevice() {}
  async searchPlaces(q) { const s = q.toLowerCase(); return PLACES.filter((p) => p.name.toLowerCase().includes(s)).slice(0, 3); }
  async createTrip(chat) {
    const id = `demo${++this.n}`;
    const km = haversine(chat.from, chat.to) / 1000;
    this.trips.set(id, { to: chat.to, queue: [], seq: 0, last: null, announced: new Set() });
    return { id, eta_minutes: Math.max(1, Math.round(km * MIN_PER_KM)) };
  }
  push(tr, text, type = 'update') { tr.queue.push({ id: String(++tr.seq), text, type }); }
  async sendLocations(id, pts) {
    const tr = this.trips.get(id); if (!tr || !pts.length) return;
    const p = pts.at(-1); tr.last = p;
    const d = haversine(p, tr.to);
    if (d < 50 && !tr.announced.has('arr')) { tr.announced.add('arr'); this.push(tr, `You have arrived at ${tr.to.name}.`, 'arrived'); tr.done = true; }
    else if (d < 200 && !tr.announced.has('next')) { tr.announced.add('next'); this.push(tr, `${tr.to.name} is next.`, 'next'); }
    else if (d < 500 && !tr.announced.has('close')) { tr.announced.add('close'); this.push(tr, 'Getting close. Get ready.', 'close'); }
    const near = PLACES.filter((x) => x.name !== tr.to.name).sort((a, b) => haversine(p, a) - haversine(p, b))[0];
    if (near && haversine(p, near) < 150 && !tr.announced.has(near.name)) { tr.announced.add(near.name); this.push(tr, `You are passing ${near.name}.`); }
  }
  async messages(id, after) {
    const tr = this.trips.get(id); if (!tr) return { messages: [] };
    const out = tr.queue.filter((m) => Number(m.id) > Number(after || 0));
    return { messages: out, finished: !!tr.done };
  }
  async nearby(lat, lng) {
    return { places: RESTAURANTS.map((r) => ({ ...r, distance_m: Math.round(haversine({ lat, lng }, r)) }))
      .sort((a, b) => a.distance_m - b.distance_m).slice(0, 5) };
  }
  async status(id) {
    const tr = this.trips.get(id); if (!tr?.last) return null;
    const d = haversine(tr.last, tr.to);
    const near = PLACES.sort((a, b) => haversine(tr.last, a) - haversine(tr.last, b))[0];
    return { distance_m: Math.round(d), minutes_left: Math.max(1, Math.round(d / 1000 * MIN_PER_KM)),
      where: `Near ${near.name}` };
  }
  async endTrip(id) { this.trips.delete(id); }
}
