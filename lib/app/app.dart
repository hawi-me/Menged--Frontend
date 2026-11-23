import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/settings/settings.dart';
import '../features/welcome/welcome_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/home/home_screen.dart';
import '../features/trip/trip_screen.dart';
import '../features/trip/trip_state.dart';
import '../features/nearby/nearby_screen.dart';
import '../features/arrived/arrived_screen.dart';
import '../features/settings/settings_screen.dart';
import '../shared/widgets.dart';
import 'theme.dart';

class MengedApp extends ConsumerWidget {
  const MengedApp({super.key, this.splash = true});
  final bool splash;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'Menged · Your journey, with confidence',
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: settings.theme,
      home: splash ? const SplashScreen(next: RootGate()) : const RootGate(),
    );
  }
}

/// Onboarding until finished, then the app — reacts to settings changes.
class RootGate extends ConsumerWidget {
  const RootGate({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 450),
    child: ref.watch(settingsProvider.select((s) => s.onboarded))
        ? const AppShell()
        : const WelcomeScreen(),
  );
}

enum AppPage { home, trip, nearby, settings }

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  AppPage page = AppPage.home;
  void go(AppPage value) => setState(() => page = value);
  @override
  Widget build(BuildContext c) {
    final trip = ref.watch(tripProvider);
    final settings = ref.watch(settingsProvider);
    ref.listen(tripProvider, (previous, next) {
      if (previous?.status != next.status &&
          (next.status == TripStatus.arrived ||
              next.status == TripStatus.active)) {
        go(AppPage.trip);
      }
    });
    final wide = MediaQuery.sizeOf(c).width >= 1000;
    final selected = page == AppPage.nearby ? AppPage.trip : page;
    final content = switch (page) {
      AppPage.home => HomeScreen(onTrip: () => go(AppPage.trip)),
      AppPage.trip =>
        trip.status == TripStatus.arrived
            ? ArrivedScreen(
                onHome: () {
                  ref.read(tripProvider.notifier).stop();
                  go(AppPage.home);
                },
              )
            : TripScreen(
                onHome: () => go(AppPage.home),
                onNearby: () => go(AppPage.nearby),
              ),
      AppPage.nearby => NearbyScreen(onBack: () => go(AppPage.trip)),
      AppPage.settings => const SettingsScreen(),
    };
    return Scaffold(
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Container(
                width: 232,
                decoration: BoxDecoration(
                  color: Theme.of(c).colorScheme.surface,
                  border: Border(
                    right: BorderSide(color: Theme.of(c).dividerColor),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 34, 22, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(left: 12),
                        child: Brand(),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 0, 48),
                        child: Text(
                          'A little guidance. A lot of freedom.',
                          style: TextStyle(fontSize: 11, color: secondary(c)),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 14, bottom: 14),
                        child: Eyebrow('Your space'),
                      ),
                      _nav(
                        c,
                        AppPage.home,
                        selected,
                        'Plan a trip',
                        Icons.home_outlined,
                      ),
                      const SizedBox(height: 8),
                      _nav(
                        c,
                        AppPage.trip,
                        selected,
                        'My trip',
                        Icons.route_outlined,
                        badge: trip.status == TripStatus.active,
                      ),
                      const SizedBox(height: 8),
                      _nav(
                        c,
                        AppPage.settings,
                        selected,
                        'Settings',
                        Icons.tune_rounded,
                      ),
                      const Spacer(),
                      Panel(
                        padding: const EdgeInsets.all(18),
                        gradient: brandGradient,
                        child: DefaultTextStyle.merge(
                          style: const TextStyle(color: Colors.white),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.headphones_rounded, color: mint),
                              const SizedBox(height: 12),
                              const Text(
                                'Your journey.\nYour way.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 17,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Clear words, gentle nudges.\nWe’re with you along the way.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.7,
                                  color: Colors.white.withValues(alpha: .75),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      TextButton.icon(
                        onPressed: () => _help(c),
                        icon: const Icon(Icons.help_outline_rounded, size: 18),
                        label: const Text('A little help'),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Text(
                          'MADE FOR EVERY JOURNEY',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.2,
                            color: secondary(c),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: Column(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 40 : 20,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(c).scaffoldBackgroundColor,
                      border: Border(
                        bottom: BorderSide(
                          color: Theme.of(c).dividerColor.withValues(alpha: .6),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        if (!wide)
                          const Brand()
                        else
                          Text(
                            switch (page) {
                              AppPage.home => 'Let’s get you there',
                              AppPage.trip => 'Your journey',
                              AppPage.nearby => 'Around you',
                              AppPage.settings => 'Make yourself at home',
                            },
                            style: TextStyle(fontSize: 14, color: secondary(c)),
                          ),
                        const Spacer(),
                        if (trip.status == TripStatus.active &&
                            (wide || MediaQuery.sizeOf(c).width > 400))
                          Tag(
                            trip.live ? 'Live trip' : 'Practice trip',
                            icon: trip.live
                                ? Icons.sensors_rounded
                                : Icons.science_outlined,
                          ),
                        const SizedBox(width: 12),
                        IconButton(
                          tooltip: settings.voice
                              ? 'Turn voice guidance off'
                              : 'Turn voice guidance on',
                          onPressed: () => ref
                              .read(settingsProvider.notifier)
                              .save(settings.copyWith(voice: !settings.voice)),
                          icon: Icon(
                            settings.voice
                                ? Icons.volume_up_outlined
                                : Icons.volume_off_outlined,
                            size: 22,
                          ),
                        ),
                        if (wide)
                          Container(
                            margin: const EdgeInsets.only(left: 14),
                            padding: const EdgeInsets.all(11),
                            decoration: const BoxDecoration(
                              gradient: brandGradient,
                              shape: BoxShape.circle,
                            ),
                            child: const Text(
                              'M',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(wide ? 40 : 20),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1240),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 320),
                            switchInCurve: Curves.easeOutCubic,
                            transitionBuilder: (child, a) => FadeTransition(
                              opacity: a,
                              child: SlideTransition(
                                position: Tween(
                                  begin: const Offset(0, .02),
                                  end: Offset.zero,
                                ).animate(a),
                                child: child,
                              ),
                            ),
                            child: KeyedSubtree(
                              key: ValueKey(page),
                              child: content,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: switch (selected) {
                AppPage.home => 0,
                AppPage.trip => 1,
                _ => 2,
              },
              onDestinationSelected: (i) =>
                  go([AppPage.home, AppPage.trip, AppPage.settings][i]),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Plan a trip',
                ),
                NavigationDestination(
                  icon: Icon(Icons.route_outlined),
                  selectedIcon: Icon(Icons.route_rounded),
                  label: 'My trip',
                ),
                NavigationDestination(
                  icon: Icon(Icons.tune_rounded),
                  label: 'Settings',
                ),
              ],
            ),
    );
  }

  Widget _nav(
    BuildContext c,
    AppPage value,
    AppPage selected,
    String label,
    IconData icon, {
    bool badge = false,
  }) => Material(
    color: selected == value ? soft(c) : Colors.transparent,
    borderRadius: BorderRadius.circular(10),
    child: ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      minTileHeight: 54,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      leading: Icon(
        icon,
        size: 21,
        color: selected == value
            ? Theme.of(c).colorScheme.primary
            : secondary(c),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: selected == value ? FontWeight.w700 : FontWeight.w400,
          color: selected == value
              ? Theme.of(c).colorScheme.primary
              : secondary(c),
        ),
      ),
      trailing: badge
          ? Semantics(
              label: 'Trip active',
              child: const Icon(Icons.circle, size: 8, color: green),
            )
          : null,
      onTap: () => go(value),
    ),
  );
  void _help(BuildContext c) => showDialog<void>(
    context: c,
    builder: (c) => AlertDialog(
      title: const Text('A little help'),
      content: const SingleChildScrollView(
        child: Text(
          'Search for a destination and start a live trip. Menged uses your location only while a trip is active, and shares clear updates it can read aloud.\n\nOn your trip, ask where you are, repeat an update, or explore nearby places. Stop trip always asks for confirmation.\n\nPrefer to practise first? A practice trip simulates the journey without using your location.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
}
