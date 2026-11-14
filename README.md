# Menged

A Flutter UI for accessible, voice-first journeys, based on [the implementation plan](Menged%20%E2%80%94%20Frontend%20Implementation%20Plan.md). No map: clear text, optional speech, gentle vibrations, and large controls.

## Run

Requires Flutter 3.44 or newer with Dart 3.12 or newer.

```sh
flutter pub get
flutter run -d chrome
```

For Android, connect a device or launch an emulator and run `flutter run`. The project includes Android, iOS, and web runners. Building iOS requires macOS and Xcode; this project uses Flutter's Swift Package Manager integration.

## Implemented UI

- **Welcome:** guidance language and voice preference, optional location and notification permission requests, and continue without granting permissions.
- **Home:** validated starting place and destination, one-time current-location lookup, editable Home/Work shortcuts, confirmation, and completed-trip history.
- **Trip:** large live-region update, remaining time/distance, where-am-I dialog, nearby restaurants, repeat, stop confirmation, and earlier updates newest first.
- **Nearby:** five sample places sorted by distance and individual read-aloud controls.
- **Arrived:** destination announcement, completed journey summary, new trip, and done.
- **Settings:** guidance language, queued app speech or screen-reader announcements, speed preview, quiet/normal/chatty alerts, vibrations, and system/light/dark appearance. Changes apply when saved.

The layout adapts from a mobile bottom navigation bar to a desktop sidebar. Text responds to system font size. Fonts and the web renderer are bundled for a self-contained web build. Preferences, saved places, onboarding completion, and the last five completed demo trips persist locally.

## Demo behavior

Trips use simulated updates every 12 seconds: a 25-minute sample journey completes in approximately 72 seconds. **Pause** freezes automatic progression; **Next update** advances manually. Trip state survives navigation between screens, and stopping cancels the timer and queued speech. Arrival is recorded once. An unfinished trip resets on app reload.

Demo distances, estimates, nearby places, and location descriptions are sample data, not real navigation. Selecting “Current location” without a lookup uses Meskel Square for the demo, as explained in confirmation. GPS is never streamed during demo trips.

The interface and demo messages are English. Amharic and Afaan Oromo select the speech-engine locale; they do not translate messages. A matching device voice must be installed. Unsupported voices fall back to the visible text. Speech and haptics depend on platform support; browsers can require a user interaction before audio plays.

## Backend boundary

`lib/core/api/api_client.dart` provides Dio wrappers for the REST paths named in the plan. Configure its base URL using:

```sh
flutter run --dart-define=API_BASE_URL=https://your-api.example
```

**The UI currently uses demo providers. Setting a URL does not enable live navigation.** The implementation guide lists endpoints but does not supply request/response schemas, authentication, or a running backend. The API wrapper's payloads are provisional and must be reconciled with the backend contract before connecting it to the providers.

`LocationService` provides one-time lookup and a platform-configured position stream for subsequent integration. Live trip creation, 15-second batching/retry, message polling, Firebase push, background trip lifecycle, reverse geocoding, place search, and server-side settings sync remain backend integration work. Notifications can be permitted during onboarding; no push service is connected. No Telegram bot code is changed by the Flutter UI implementation.

Android location, foreground service, notification, vibration, internet, and TTS declarations are included; iOS has a location-use description. The foreground location stream is intentionally not started by demo mode. Production background behavior and speech with the phone locked require testing on real devices.

## Verify

```sh
flutter analyze
flutter test
flutter build web --no-web-resources-cdn
```

The verified web target is the default JavaScript build. The current `flutter_tts` dependency reports Wasm compatibility warnings.

The widget suite covers onboarding without permissions, required-field validation, trip confirmation, nearby places, canceled/confirmed stop, canceled update timers, arrival and history persistence, saved dark mode, and all six screens at 390 px with 100%/200% text in both themes.

Before real-world use, complete the plan's TalkBack/VoiceOver, native permission, GPS, custom vibration, weak-network, screen-off, and real-user checks on physical devices. Web preview does not verify these native behaviors.

Chrome previews verified the rendered welcome, home, trip, nearby, and settings screens. Flutter's browser accessibility overlay blocked some automated pointer interactions in Settings; preference changes are covered by the passing widget test. Native screen-reader behavior still needs device testing.

## Previews

[Home on desktop](docs/screenshots/home-desktop.png) · [Home on a phone](docs/screenshots/home-mobile.png) · [Trip](docs/screenshots/trip-desktop.png)

## Structure

```text
lib/
  app/                  App shell, navigation, theme
  core/
    api/                REST boundary
    settings/           Persisted preferences and saved places
    speech/             Sequential speech queue
    haptics/            Alert vibration patterns
    location/           Permission-aware lookup and stream
  features/
    welcome/
    home/
    trip/               Riverpod trip state and simulated route
    nearby/
    arrived/
    settings/
  shared/               Accessible reusable widgets and journey artwork
```

The bundled Liberation Sans font is distributed under the license in `assets/fonts/LICENSE.txt`.
