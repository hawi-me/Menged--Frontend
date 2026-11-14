# Menged — Frontend Implementation Plan

Nov 14, 2026 · @wish

The Telegram bot is the hackathon front end; the Flutter app follows on the same backend and adds what a bot cannot do: speaking on its own and custom vibration. Both show no map: only words, voice and a few large buttons.

## Screen flow

&#91;embedded content: app screen flow · 6 screens\]

The user spends almost all of a trip on the Trip screen; Nearby places opens from it and returns to it, and Stop trip also returns to Home.

## Telegram bot interface

The bot's interface is its messages and buttons. Keep every message to one or two short sentences, so it reads well aloud and on a lock screen.

**Conversation for one trip**

1. **/start**: "Welcome to Menged. Which language?" with buttons *English*, *\[Language 2\]*, *\[Language 3\]*. Then "Do you want voice messages?" *Yes* / *No*.
2. **/trip**: "Where are you starting?" with a *Share my location* button, or the user types a place name.
3. "Where are you going?" The user types a place. If several places match, show up to 3 as buttons.
4. Confirm: "Meskel Square to Bole Medhanialem, about 25 minutes. Start?" *Start* / *Change*.
5. "Please share your live location for the trip." with a short how-to the first time (paperclip, Location, Share live location).
6. Updates arrive as the backend sends them; the main buttons stay at the bottom.
7. Arrival: "You have arrived at Bole Medhanialem." then *Rate this trip* / *New trip*.

**Persistent buttons (reply keyboard during a trip)**

| Button | Answer |
| --- | --- |
| Where am I? | Street and nearest landmark |
| Time left | Distance and time left |
| Nearby restaurants | Up to 5, nearest first, with distance |
| Stop trip | Asks once to confirm, then ends |

Use a reply keyboard, not inline buttons, for these four: it stays at the bottom of the chat and screen readers find it in the same place every time.

**Voice notes**

- Send the text message first, then the voice note, so deaf and hearing users both get the update.
- Telegram does not play voice notes on its own; the user taps play. This is the main limit of the bot, and the reason for the app.
- Keep each note under 10 seconds.

## Mobile app tech stack

Flutter builds Android and iOS from one codebase and has good screen-reader support. Start with Android: it is the easiest to build and test on during a hackathon.

| Job | Package | Note |
| --- | --- | --- |
| Location | `geolocator` | Position stream; Android foreground notification keeps tracking while the screen is off |
| Voice | `flutter_tts` | Uses the phone's own speech engine; check each language is installed |
| Vibration | `vibration` | Custom patterns per alert type |
| State | `flutter_riverpod` | Simple, testable state for the trip |
| Backend calls | `dio` | Talks to the REST API in the backend plan |
| Push messages | `firebase_messaging` | Delivers messages when the app is in the background |
| Local settings | `shared_preferences` | Language, voice, alert level, saved places |
| Permissions | `permission_handler` | Location and notification permission screens |

Check each package's current version and platform notes when you add it.

## Screens

Six screens. Each has one main action, a large heading, and no map.

| Screen | Shows | Main actions |
| --- | --- | --- |
| Welcome | Language choice, voice on or off, why location is needed | Allow location, Allow notifications, Continue |
| Home | "From" (defaults to current location) and "To" fields, saved places (Home, Work) | Start my trip |
| Trip | Latest update in large text, time left, distance left; older updates below | Where am I?, Nearby restaurants, Repeat, Stop trip |
| Nearby places | Up to 5 restaurants, name and distance, nearest first | Read aloud, Back to trip |
| Arrived | "You have arrived at …" in large text | New trip, Done |
| Settings | Language, voice speed, alert level (quiet, normal, chatty), vibration on or off | Save |

**Trip screen layout, top to bottom**

1. Latest update, at the largest text size ("You are passing Meskel Square").
2. Time left and distance left, one line each.
3. Three big buttons in a column: *Where am I?*, *Nearby restaurants*, *Repeat*.
4. *Stop trip* at the bottom, separate from the others so it is not pressed by mistake.
5. Earlier updates in a list below, newest first.

## Location, voice and vibration

The app collects location and speaks; the backend decides what to say. This keeps the rules in one place for the bot and the app.

**Location**

- During a trip, read the position stream every 10 seconds or every 20 m, whichever comes first.
- Send points to the backend in small batches (every 15 seconds), so a weak connection does not lose them.
- On Android, run tracking with a visible foreground notification ("Menged is guiding your trip"), so it keeps working with the screen off.
- Stop tracking the moment the trip ends.

**Voice**

- Every new message from the backend goes into a speech queue and is spoken in order, never on top of each other.
- *Repeat* replays the last message.
- If a screen reader (TalkBack or VoiceOver) is on, the app and the screen reader can talk over each other. Give users a setting: *Speak with app voice* (default) or *Let my screen reader announce it*.
- Voice speed is adjustable in Settings.

**Vibration patterns**

| Alert | Pattern | Meaning |
| --- | --- | --- |
| Normal update | One short buzz | New information |
| Getting close | Two short buzzes | Get ready |
| Next | Three short buzzes | Your destination is next |
| Arrived | One long buzz | You are there |
| Problem | Long, short, long | Location lost or connection lost |

Test these patterns with real users; keep them if people can tell them apart without explanation.

## Accessibility requirements

Every screen must pass this list before it counts as done.

- [ ] Every button and icon has a spoken label (Flutter `Semantics` or the widget's `semanticLabel`)
- [ ] Tap targets are at least 48 by 48 dp
- [ ] Text follows the phone's font-size setting, up to 200%, without being cut off; no fixed heights on text boxes
- [ ] Text contrast is at least 4.5:1 against its background
- [ ] Colour never carries meaning alone; every state also has words
- [ ] Screen-reader focus order matches the visual order, top to bottom
- [ ] The latest trip update is marked as a live region, so screen readers announce changes
- [ ] Every action works with one tap; no swipes, long presses or pinch-zoom required
- [ ] Every voice message also appears as text, for deaf users
- [ ] Dark mode supported, with the same contrast

## Code structure and state

Organise the app by feature, so two developers can work without clashing.

```
lib/
  main.dart
  app/            theme, routes, localisation
  core/
    api/          dio client, endpoint calls
    location/     position stream, batching
    speech/       speech queue (flutter_tts)
    haptics/      vibration patterns
    settings/     shared_preferences wrapper
  features/
    welcome/
    home/
    trip/         trip screen + trip state
    nearby/
    arrived/
    settings/
```

**State (Riverpod providers)**

| Provider | Holds | Changed by |
| --- | --- | --- |
| settingsProvider | Language, voice on, voice speed, alert level, vibration | Settings screen |
| tripProvider | Trip id, status, time left, distance left, latest message, message history | Backend replies and push messages |
| locationProvider | Current position, accuracy, tracking on or off | Location service |
| nearbyProvider | Nearby places list | Nearby screen request |

**API calls used** (from the backend plan): `POST /v1/devices`, `POST /v1/trips`, `POST /v1/trips/{id}/locations`, `GET /v1/trips/{id}/messages`, `GET /v1/places/nearby`, `POST /v1/trips/{id}/end`, `GET/PUT /v1/me/settings`.

When the app gets a new message (by push or by polling every 15 seconds as a fallback), it updates `tripProvider`, adds the text to the screen, queues it for speech, and plays the matching vibration.

## Build plan

The bot interface is built with the backend (see the backend plan). This plan covers the app, for one frontend developer over three days. If time is short, stop after Day 2: Home, Trip and voice are enough for the demo.

**Day 1: the skeleton**

- [ ] Create the Flutter project; set theme, large text styles, dark mode
- [ ] Welcome screen with location and notification permissions
- [ ] Home screen with From and To fields
- [ ] API client; create a trip against the backend

**Day 2: the trip speaks**

- [ ] Trip screen layout
- [ ] Location stream and batching to the backend
- [ ] Receive messages (polling first, push if time allows)
- [ ] Speech queue and Repeat button
- [ ] Vibration patterns
- [ ] Arrived screen

**Day 3: details and polish**

- [ ] Nearby places screen with Read aloud
- [ ] Settings screen
- [ ] Demo mode: play a recorded route instead of real GPS
- [ ] Accessibility checklist on every screen
- [ ] Rehearse the demo on a real phone

## Testing

| Test | How | Pass when |
| --- | --- | --- |
| Screen reader | Turn on TalkBack; complete a whole trip without looking at the screen | Every control is announced; the trip can be started, followed and ended |
| Large text | Set phone font size to the largest; open every screen | Nothing is cut off or overlapping |
| Simulated route | Demo mode replays a recorded route | Messages arrive in order, with the right vibration |
| Real trip | Ride a real short route with the app | Arrival alert comes before the stop, not after |
| Screen off | Lock the phone during a trip | Updates are still spoken |
| Weak network | Turn on airplane mode for 1 minute mid-trip | Points are sent when the connection returns; no crash |
| Real users | 3 to 5 people, including someone with low vision and an older user | They finish a trip without help; note where they hesitate |
