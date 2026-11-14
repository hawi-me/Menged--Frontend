# Menged Telegram bot

Implements the "Telegram bot interface" section of the Frontend Implementation Plan. No npm dependencies (Node 20.6+).

```
cp .env.example .env     # put your @BotFather token in it
npm start                # long polling
npm test
```

- Without `API_BASE_URL` it runs a built-in demo backend (Addis places, straight-line guidance).
- With `API_BASE_URL` it calls the backend plan's REST API (`src/backend.js`; payload shapes are assumptions, adjust there).
- Flow: /start (language, voice) → /trip (from, to, confirm) → live location → updates → arrival.
- Reply keyboard during a trip: Where am I? / Time left / Nearby restaurants / Stop trip (asks once).
- Updates: text first, then a voice note if the backend message has `audio_url`.
- Location points are batched every 15 s and kept if the network fails; messages polled every 10 s.
- Only English is translated; add languages in `src/i18n.js`. State is in memory (lost on restart).
- Demo: share a live location, or send a one-off location near the destination to trigger arrival.
