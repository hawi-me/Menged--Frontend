import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:menged/app/app.dart';
import 'package:menged/core/settings/settings.dart';
import 'package:menged/features/trip/trip_state.dart';
import 'package:menged/features/home/home_screen.dart';
import 'package:menged/features/trip/trip_screen.dart';
import 'package:menged/features/nearby/nearby_screen.dart';
import 'package:menged/features/arrived/arrived_screen.dart';
import 'package:menged/features/settings/settings_screen.dart';
import 'package:menged/features/welcome/welcome_screen.dart';
import 'package:menged/app/theme.dart';
import 'package:menged/core/haptics/haptics_service.dart';
import 'package:menged/features/tour/story_widgets.dart';

Future<SharedPreferences> preferences({bool onboarded = true}) async {
  SharedPreferences.setMockInitialValues({
    'menged.settings': jsonEncode(
      AppSettings(
        onboarded: onboarded,
        voice: false,
        vibration: false,
      ).toJson(),
    ),
  });
  return SharedPreferences.getInstance();
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('MengedSans')
      ..addFont(rootBundle.load('assets/fonts/MengedSans-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/MengedSans-Bold.ttf'));
    await loader.load();
  });
  testWidgets('First-time welcome continues without optional permissions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = await preferences(onboarded: false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [preferencesProvider.overrideWithValue(prefs)],
        child: const MengedApp(splash: false),
      ),
    );
    expect(find.text('More confidence.\nEvery journey.'), findsOneWidget);
    await tapVisible(tester, find.text('Let’s get started'));
    expect(find.text('Where are we going?'), findsOneWidget);
    expect(jsonDecode(prefs.getString('menged.settings')!)['onboarded'], true);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Full demo: validation, start, nearby, stop confirmation, arrival',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final prefs = await preferences();
      final container = ProviderContainer(
        overrides: [preferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MengedApp(splash: false),
        ),
      );
      await tapVisible(tester, find.text('Start my trip'));
      expect(find.text('Where would you like to go?'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Bole Medhanialem',
      );
      await tapVisible(tester, find.text('Start my trip'));
      expect(find.text('Ready to go?'), findsOneWidget);
      await tapVisible(tester, find.text('Start demo trip'));
      expect(find.text('You’re on your way.'), findsOneWidget);
      await tapVisible(tester, find.text('Nearby restaurants'));
      expect(find.text('Tomoca Coffee'), findsOneWidget);
      expect(
        container.read(nearbyProvider).map((p) => p.distance),
        orderedEquals([120, 240, 380, 510, 650]),
      );
      await tapVisible(tester, find.text('Back to my trip').first);
      await tapVisible(tester, find.text('Stop trip'));
      await tapVisible(tester, find.text('Keep going'));
      expect(container.read(tripProvider).status, TripStatus.active);
      await tapVisible(tester, find.text('Stop trip'));
      await tapVisible(tester, find.text('Yes, stop trip'));
      expect(container.read(tripProvider).status, TripStatus.idle);
      expect(find.text('Where are we going?'), findsOneWidget);
      // Timer must stay stopped even after the next scheduled update.
      await tester.pump(const Duration(seconds: 20));
      expect(container.read(tripProvider).messages, isEmpty);
      container
          .read(tripProvider.notifier)
          .start('Meskel Square', 'Bole Medhanialem');
      await tapVisible(tester, find.text('My trip').first);
      for (var i = 0; i < 6; i++) {
        container.read(tripProvider.notifier).advance();
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(
        find.text('You have arrived at\nBole Medhanialem.'),
        findsOneWidget,
      );
      expect(container.read(recentTripsProvider).length, 1);
      expect(prefs.getString('menged.recent'), contains('Bole Medhanialem'));
      await tapVisible(tester, find.text('Start a new trip'));
      expect(find.text('Where are we going?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Settings save persists theme and speech preferences', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = await preferences();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [preferencesProvider.overrideWithValue(prefs)],
        child: const MengedApp(splash: false),
      ),
    );
    await tapVisible(tester, find.text('Settings').first);
    await tapVisible(tester, find.byType(DropdownButtonFormField<ThemeMode>));
    await tapVisible(tester, find.text('Dark').last);
    await tapVisible(tester, find.text('Save preferences'));
    expect(jsonDecode(prefs.getString('menged.settings')!)['theme'], 'dark');
    expect(
      Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });
  for (final dark in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'All six screens at 390px, ${scale}x text, ${dark ? 'dark' : 'light'}',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final prefs = await preferences();
          final container = ProviderContainer(
            overrides: [preferencesProvider.overrideWithValue(prefs)],
          );
          addTearDown(container.dispose);
          container
              .read(tripProvider.notifier)
              .start('Meskel Square', 'Bole Medhanialem');
          final screens = <Widget>[
            const WelcomeScreen(),
            HomeScreen(onTrip: () {}),
            TripScreen(onHome: () {}, onNearby: () {}),
            NearbyScreen(onBack: () {}),
            ArrivedScreen(onHome: () {}),
            const SettingsScreen(),
          ];
          for (final screen in screens) {
            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: container,
                child: MaterialApp(
                  theme: appTheme(dark ? Brightness.dark : Brightness.light),
                  builder: (c, child) => MediaQuery(
                    data: MediaQuery.of(
                      c,
                    ).copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
                  home: screen is WelcomeScreen
                      ? screen
                      : Scaffold(
                          body: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: screen,
                          ),
                        ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason:
                  '${screen.runtimeType} must handle enlarged text without layout errors',
            );
            await tester.pumpWidget(const SizedBox.shrink());
          }
          container.read(tripProvider.notifier).stop();
        },
      );
    }
  }

  testWidgets('One-screen setup saves language, Tour mode and voice', (
    tester,
  ) async {
    final prefs = await preferences(onboarded: false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [preferencesProvider.overrideWithValue(prefs)],
        child: const MengedApp(splash: false),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('አማርኛ'));
    await tapVisible(tester, find.text('Tour'));
    await tapVisible(tester, find.text('Let’s get started'));
    final saved = jsonDecode(prefs.getString('menged.settings')!);
    expect(saved['onboarded'], true);
    expect(saved['mode'], 'tour');
    expect(saved['language'], 'Amharic');
    expect(find.text('Where are we going?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Story card shows the source, Tell me more and Skip', (
    tester,
  ) async {
    final prefs = await preferences();
    final story = TripMessage(
      '🏛 On your right is Meskel Square. The city’s main square.\n— Source: Wikipedia',
      DateTime(2026),
      AlertKind.normal,
      type: 'tour_story',
      params: const {
        'place_id': 7,
        'place': 'Meskel Square',
        'source': 'wikipedia',
        'has_more': true,
      },
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [preferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: appTheme(Brightness.light),
          home: Scaffold(body: StoryCard(message: story)),
        ),
      ),
    );
    expect(find.text('Meskel Square'), findsOneWidget);
    expect(find.text('Source: Wikipedia'), findsOneWidget);
    expect(find.textContaining('— Source'), findsNothing); // shown as a chip
    expect(find.text('Tell me more'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(story.isStory && story.placeId == 7, isTrue);
    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

