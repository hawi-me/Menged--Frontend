import { t, languages } from './i18n.js';
import { inline, reply } from './telegram.js';

const POLL_MS = 10_000, BATCH_MS = 15_000;
const list = (r, key) => (Array.isArray(r) ? r : r?.[key] ?? []);

export class Bot {
  constructor(tg, api) { this.tg = tg; this.api = api; this.chats = new Map(); }

  chat(id) {
    if (!this.chats.has(id)) this.chats.set(id, { id, lang: 'en', voice: true, step: 'idle', buffer: [], seenHowTo: false });
    return this.chats.get(id);
  }
  tripKeyboard(c) {
    const L = (k) => t(c.lang, k);
    return reply([[L('whereAmI'), L('timeLeft')], [L('nearby')], [L('stop')]], { is_persistent: true });
  }
  async safe(c, fn) {
    try { await fn(); } catch (e) { console.error(e.message); await this.tg.send(c.id, t(c.lang, 'backendDown')).catch(() => {}); }
  }

  async handle(u) {
    if (u.callback_query) return this.onCallback(u.callback_query);
    const m = u.message ?? u.edited_message;
    if (!m) return;
    const c = this.chat(m.chat.id);
    if (m.location) return this.onLocation(c, m.location, !!u.edited_message);
    if (!m.text) return;
    return this.safe(c, () => this.onText(c, m.text.trim()));
  }

  async onText(c, text) {
    const L = (k, ...a) => t(c.lang, k, ...a);
    if (text === '/start') {
      c.step = 'lang';
      return this.tg.send(c.id, L('chooseLang'), inline([Object.entries(languages).map(([k, v]) => [v, `lang:${k}`])]));
    }
    if (text === '/trip') return this.beginTrip(c);
    // Reply-keyboard buttons during a trip
    if (c.tripId) {
      if (text === L('whereAmI')) return this.whereAmI(c);
      if (text === L('timeLeft')) return this.timeLeft(c);
      if (text === L('nearby')) return this.nearby(c);
      if (text === L('stop')) return this.tg.send(c.id, L('confirmStop'), inline([[[L('stopYes'), 'stop:yes'], [L('stopNo'), 'stop:no']]]));
    }
    if (c.step === 'from') return this.pickPlace(c, text, 'from');
    if (c.step === 'to') return this.pickPlace(c, text, 'to');
    if (!c.tripId) return this.tg.send(c.id, L('noTrip'));
  }

  async onCallback(q) {
    const c = this.chat(q.message.chat.id), L = (k, ...a) => t(c.lang, k, ...a);
    await this.tg.answer(q.id);
    const [kind, val] = q.data.split(':');
    return this.safe(c, async () => {
      if (kind === 'lang') {
        c.lang = val in languages ? val : 'en';
        return this.tg.send(c.id, L('askVoice'), inline([[[L('yes'), 'voice:1'], [L('no'), 'voice:0']]]));
      }
      if (kind === 'voice') {
        c.voice = val === '1'; await this.api.registerDevice(c).catch(() => {});
        return this.tg.send(c.id, L('ready'));
      }
      if (kind === 'place') { const p = c.candidates?.[Number(val.split('.')[1])]; if (p) return this.setPlace(c, val.split('.')[0], p); }
      if (kind === 'go') return val === 'yes' ? this.askLive(c) : this.beginTrip(c);
      if (kind === 'stop') return val === 'yes' ? this.endTrip(c) : this.tg.send(c.id, L('started'), this.tripKeyboard(c));
      if (kind === 'rate') return this.tg.send(c.id, L('thanks'));
      if (kind === 'new') return this.beginTrip(c);
      if (kind === 'rateAsk') return this.tg.send(c.id, L('rateAsk'), inline([[1, 2, 3, 4, 5].map((n) => [`${n}`, 'rate:' + n])]));
    });
  }

  beginTrip(c) {
    if (c.tripId) return this.tg.send(c.id, t(c.lang, 'started'), this.tripKeyboard(c));
    c.step = 'from'; c.from = c.to = null;
    return this.tg.send(c.id, t(c.lang, 'askFrom'), reply([[{ text: t(c.lang, 'shareLoc'), request_location: true }]], { one_time_keyboard: true }));
  }

  async pickPlace(c, text, which) {
    const r = list(await this.api.searchPlaces(text, c.last), 'places').slice(0, 3);
    if (!r.length) return this.tg.send(c.id, t(c.lang, 'noMatch'));
    if (r.length === 1) return this.setPlace(c, which, r[0]);
    c.candidates = r;
    return this.tg.send(c.id, t(c.lang, 'pickPlace'), inline(r.map((p, i) => [[p.name, `place:${which}.${i}`]])));
  }

  async setPlace(c, which, p) {
    c[which] = p;
    if (which === 'from') { c.step = 'to'; return this.tg.send(c.id, t(c.lang, 'askTo'), { remove_keyboard: true }); }
    c.step = 'confirm';
    const trip = await this.api.createTrip(c);
    c.pending = trip;
    return this.tg.send(c.id, t(c.lang, 'confirm', c.from.name, c.to.name, trip.eta_minutes),
      inline([[[t(c.lang, 'start'), 'go:yes'], [t(c.lang, 'change'), 'go:no']]]));
  }

  async askLive(c) {
    c.tripId = c.pending.id; c.step = 'live'; c.afterId = null; c.pollFailed = 0;
    await this.tg.send(c.id, t(c.lang, 'shareLive'), this.tripKeyboard(c));
    if (!c.seenHowTo) { c.seenHowTo = true; await this.tg.send(c.id, t(c.lang, 'howTo')); }
    c.timers = [setInterval(() => this.flush(c), BATCH_MS), setInterval(() => this.poll(c), POLL_MS)];
  }

  // A location in a message: first live share starts the trip; edits are live updates.
  onLocation(c, loc, edited) {
    const p = { lat: loc.latitude, lng: loc.longitude, accuracy: loc.horizontal_accuracy, ts: new Date().toISOString() };
    c.last = p;
    if (c.step === 'from') return this.safe(c, () => this.setPlace(c, 'from', { name: 'your location', lat: p.lat, lng: p.lng }));
    if (!c.tripId) return;
    c.lastFix = Date.now(); c.lostWarned = false;
    c.buffer.push(p);
    if (!edited) return this.safe(c, () => this.tg.send(c.id, t(c.lang, 'started'), this.tripKeyboard(c)));
  }

  async flush(c) {
    if (!c.tripId || !c.buffer.length) return;
    const pts = c.buffer.splice(0);
    try { await this.api.sendLocations(c.tripId, pts); } catch { c.buffer.unshift(...pts); } // keep points on weak network
    if (c.lastFix && Date.now() - c.lastFix > 60_000 && !c.lostWarned) {
      c.lostWarned = true; this.tg.send(c.id, t(c.lang, 'lostLoc')).catch(() => {});
    }
  }

  async poll(c) {
    if (!c.tripId || c.polling) return;
    c.polling = true;
    try {
      const r = await this.api.messages(c.tripId, c.afterId);
      for (const m of list(r, 'messages')) {
        c.afterId = m.id ?? c.afterId;
        await this.tg.send(c.id, m.text, this.tripKeyboard(c));      // text first, then voice
        if (c.voice && m.audio_url) await this.tg.voice(c.id, m.audio_url).catch((e) => console.error(e.message));
        if (m.type === 'arrived') return this.finish(c);
      }
      if (r?.finished) return this.finish(c);
    } catch (e) { console.error('poll', e.message); } finally { c.polling = false; }
  }

  stopTimers(c) { (c.timers ?? []).forEach(clearInterval); c.timers = []; c.buffer = []; c.tripId = null; c.step = 'idle'; }

  async finish(c) {
    const to = c.to?.name ?? '';
    this.stopTimers(c);
    await this.tg.send(c.id, t(c.lang, 'arrived', to), { remove_keyboard: true });
    return this.tg.send(c.id, t(c.lang, 'rateAsk'), inline([[[t(c.lang, 'rate'), 'rateAsk'], [t(c.lang, 'newTrip'), 'new']]])).catch(() => {});
  }

  async endTrip(c) {
    const id = c.tripId; this.stopTimers(c);
    await this.api.endTrip(id).catch(() => {});
    return this.tg.send(c.id, t(c.lang, 'stopped'), { remove_keyboard: true });
  }

  async whereAmI(c) {
    if (!c.last) return this.tg.send(c.id, t(c.lang, 'noLocation'));
    await this.flush(c);
    const s = await this.api.status(c.tripId);
    return this.tg.send(c.id, s?.where ?? t(c.lang, 'noLocation'));
  }
  async timeLeft(c) {
    if (!c.last) return this.tg.send(c.id, t(c.lang, 'noLocation'));
    await this.flush(c);
    const s = await this.api.status(c.tripId);
    if (!s) return this.tg.send(c.id, t(c.lang, 'noLocation'));
    return this.tg.send(c.id, t(c.lang, 'left', (s.distance_m / 1000).toFixed(1), s.minutes_left));
  }
  async nearby(c) {
    if (!c.last) return this.tg.send(c.id, t(c.lang, 'noLocation'));
    const places = list(await this.api.nearby(c.last.lat, c.last.lng), 'places').slice(0, 5);
    if (!places.length) return this.tg.send(c.id, t(c.lang, 'noNearby'));
    return this.tg.send(c.id, places.map((p, i) => `${i + 1}. ${p.name}, ${p.distance_m} m`).join('\n'));
  }
}
