// Minimal Telegram Bot API client (no dependencies; Node 20+ fetch).
export class Telegram {
  constructor(token) { this.base = `https://api.telegram.org/bot${token}/`; }
  async call(method, body = {}) {
    const res = await fetch(this.base + method, {
      method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body),
    });
    const j = await res.json();
    if (!j.ok) throw new Error(`${method}: ${j.description}`);
    return j.result;
  }
  getUpdates(offset) {
    return this.call('getUpdates', { offset, timeout: 30,
      allowed_updates: ['message', 'edited_message', 'callback_query'] });
  }
  send(chat_id, text, reply_markup) { return this.call('sendMessage', { chat_id, text, reply_markup }); }
  answer(id) { return this.call('answerCallbackQuery', { callback_query_id: id }).catch(() => {}); }
  async voice(chat_id, url) {
    const res = await fetch(url);
    const form = new FormData();
    form.append('chat_id', String(chat_id));
    form.append('voice', new Blob([await res.arrayBuffer()], { type: 'audio/ogg' }), 'update.ogg');
    const r = await fetch(this.base + 'sendVoice', { method: 'POST', body: form });
    if (!(await r.json()).ok) throw new Error('sendVoice failed');
  }
}
export const inline = (rows) => ({ inline_keyboard: rows.map((r) => r.map(([text, data]) => ({ text, callback_data: data }))) });
export const reply = (rows, extra = {}) => ({ keyboard: rows.map((r) => r.map((text) => (typeof text === 'string' ? { text } : text))),
  resize_keyboard: true, ...extra });
