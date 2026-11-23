import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../app/theme.dart';
import '../../core/api/api_client.dart';
import '../../core/compass/compass_service.dart';
import '../../core/location/location_service.dart';
import '../../core/settings/settings.dart';
import '../../shared/widgets.dart';
import '../trip/trip_state.dart';
import 'story_widgets.dart';

Future<void> showWhatIsThis(BuildContext c) => showModalBottomSheet<void>(
  context: c,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => const WhatIsThisSheet(),
);

/// Point the phone at a building and hear what it is (GET /v1/what).
class WhatIsThisSheet extends ConsumerStatefulWidget {
  const WhatIsThisSheet({super.key});
  @override
  ConsumerState<WhatIsThisSheet> createState() => _WhatState();
}

class _WhatState extends ConsumerState<WhatIsThisSheet> {
  StreamSubscription<double>? _compass;
  double? heading;
  Position? here;
  WhatResult? result;
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _compass = CompassService().headings().listen(
      (h) => mounted ? setState(() => heading = h) : null,
    );
    // Warm up a GPS fix while the user aims.
    LocationService()
        .accurate(target: 30, wait: const Duration(seconds: 10))
        .then((p) => here = p, onError: (_) {});
  }

  @override
  void dispose() {
    _compass?.cancel();
    super.dispose();
  }

  Future<void> _identify() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final p =
          here ??
          await LocationService().accurate(
            target: 40,
            wait: const Duration(seconds: 8),
          );
      here = p;
      final r = await ref
          .read(apiProvider)
          .what(p.latitude, p.longitude, heading: heading);
      if (!mounted) return;
      setState(() => result = r);
      await ref
          .read(speechProvider)
          .speak(
            r.text.split('\n— ').first,
            ref.read(settingsProvider),
            force: true,
          );
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is Exception && '$e'.startsWith('Exception: ')
              ? '$e'.substring(11)
              : 'Couldn’t look that up. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final r = result;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('What is this?', style: Theme.of(c).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              heading == null
                  ? 'Hold your phone up and point it at a building or place.'
                  : 'Point the back of your phone at a building, then tap Identify.',
              textAlign: TextAlign.center,
              style: TextStyle(color: secondary(c)),
            ),
            const SizedBox(height: 24),
            Semantics(
              label: heading == null
                  ? 'Compass unavailable, the nearest place will be used'
                  : 'Pointing ${_cardinal(heading!)}',
              child: _Dial(heading: heading),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: busy ? null : _identify,
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.travel_explore_rounded),
                label: Text(busy ? 'Looking…' : 'Identify'),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 16),
              Text(
                error!,
                style: TextStyle(color: Theme.of(c).colorScheme.error),
              ),
            ],
            if (r != null) ...[
              const SizedBox(height: 20),
              Semantics(
                liveRegion: true,
                child: Panel(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (r.name != null)
                        Text(r.name!, style: Theme.of(c).textTheme.titleLarge),
                      if (r.distance != null)
                        Text(
                          'About ${r.distance!.round()} m away',
                          style: Theme.of(c).textTheme.bodySmall,
                        ),
                      const SizedBox(height: 10),
                      Text(
                        r.text.split('\n— ').first.replaceFirst('👉 ', ''),
                        style: const TextStyle(fontSize: 17, height: 1.55),
                      ),
                      if (r.source != null) ...[
                        const SizedBox(height: 14),
                        SourceChip(
                          wikipedia: r.source == 'wikipedia',
                          url: r.url,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _cardinal(double h) => const [
    'north',
    'north-east',
    'east',
    'south-east',
    'south',
    'south-west',
    'west',
    'north-west',
  ][((h + 22.5) % 360 ~/ 45)];
}

class _Dial extends StatelessWidget {
  const _Dial({this.heading});
  final double? heading;
  @override
  Widget build(BuildContext c) => SizedBox(
    width: 180,
    height: 180,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: soft(c),
            border: Border.all(color: Theme.of(c).dividerColor, width: 2),
          ),
        ),
        // The dial turns so "N" always points north; the arrow is where you point.
        if (heading != null)
          AnimatedRotation(
            turns: -heading! / 360,
            duration: const Duration(milliseconds: 200),
            child: const SizedBox.expand(
              child: Align(
                alignment: Alignment(0, -.82),
                child: Text('N', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        Container(
          width: 84,
          height: 84,
          decoration: const BoxDecoration(
            gradient: brandGradient,
            shape: BoxShape.circle,
          ),
          child: Icon(
            heading == null
                ? Icons.my_location_rounded
                : Icons.navigation_rounded,
            color: Colors.white,
            size: 42,
          ),
        ),
        if (heading != null)
          Positioned(
            bottom: 18,
            child: Text(
              '${heading!.round()}°',
              style: TextStyle(color: secondary(c), fontSize: 12),
            ),
          ),
      ],
    ),
  );
}
