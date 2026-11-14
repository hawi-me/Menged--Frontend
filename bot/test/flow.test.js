import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Bot } from '../src/bot.js';
import { DemoBackend } from '../src/backend.js';

const sent = [];
const tg = { send: async (id, text, kb) => sent.push({ text, kb }), answer: async () => {}, voice: async () => {} };
const msg = (text) => ({ message: { chat: { id: 1 }, text } });
const cb = (data) => ({ callback_query: { id: 'x', data, message: { chat: { id: 1 } } } });

test('full trip to arrival', async () => {
  const bot = new Bot(tg, new DemoBackend());
  await bot.handle(msg('/start')); await bot.handle(cb('lang:en')); await bot.handle(cb('voice:0'));
  await bot.handle(msg('/trip'));
  await bot.handle(msg('Meskel'));
  await bot.handle(msg('Bole Medhanialem'));
  assert.match(sent.at(-1).text, /Meskel Square to Bole Medhanialem, about \d+ minutes/);
  await bot.handle(cb('go:yes'));
  const c = bot.chat(1);
  await bot.handle({ message: { chat: { id: 1 }, location: { latitude: 9.0107, longitude: 38.7612 } } });
  await bot.timeLeft(c);
  assert.match(sent.at(-1).text, /km left/);
  await bot.nearby(c);
  assert.match(sent.at(-1).text, /^1\. /);
  await bot.handle({ edited_message: { chat: { id: 1 }, location: { latitude: 8.9961, longitude: 38.7846 } } });
  await bot.flush(c); await bot.poll(c);
  assert.ok(sent.some((s) => s.text === 'You have arrived at Bole Medhanialem.'));
  assert.equal(c.tripId, null);
});
