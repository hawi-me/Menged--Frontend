import { Telegram } from './telegram.js';
import { Backend, DemoBackend } from './backend.js';
import { Bot } from './bot.js';

const token = process.env.TELEGRAM_BOT_TOKEN;
if (!token) { console.error('Set TELEGRAM_BOT_TOKEN (see .env.example)'); process.exit(1); }
const base = process.env.API_BASE_URL;
const api = base ? new Backend(base) : new DemoBackend();
console.log(base ? `Backend: ${base}` : 'Backend: built-in DEMO (set API_BASE_URL for the real one)');

const bot = new Bot(new Telegram(token), api);
let offset = 0;
for (;;) {
  try {
    for (const u of await bot.tg.getUpdates(offset)) {
      offset = u.update_id + 1;
      bot.handle(u).catch((e) => console.error(e));
    }
  } catch (e) { console.error('getUpdates:', e.message); await new Promise((r) => setTimeout(r, 3000)); }
}
