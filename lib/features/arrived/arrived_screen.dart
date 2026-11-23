import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../trip/trip_state.dart';
import '../../shared/widgets.dart';

class ArrivedScreen extends ConsumerWidget {
  const ArrivedScreen({super.key, required this.onHome});
  final VoidCallback onHome;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final trip = ref.watch(tripProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Tag(
              trip.live ? 'Journey complete' : 'Demo journey complete',
              icon: Icons.check_circle_outline_rounded,
            ),
            const SizedBox(height: 20),
            const Reveal(child: JourneyArt(size: 240)),
            const SizedBox(height: 20),
            Semantics(
              liveRegion: true,
              header: true,
              child: Text(
                'You have arrived at\n${trip.to}.',
                textAlign: TextAlign.center,
                style: Theme.of(c).textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'One more journey, a little more confidence.\nThanks for letting Menged come along.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, height: 1.8, color: secondary(c)),
            ),
            const SizedBox(height: 32),
            Panel(
              child: Column(
                children: [
                  const Eyebrow('A moment to look back'),
                  const SizedBox(height: 16),
                  Text(
                    '${trip.from} → ${trip.to}',
                    textAlign: TextAlign.center,
                    style: Theme.of(c).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trip.live
                        ? '${((trip.totalM ?? 0) / 1000).toStringAsFixed(1)} km travelled'
                        : '25 simulated minutes · 5.2 km',
                    style: TextStyle(color: secondary(c)),
                  ),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text(
                    trip.live
                        ? 'Guidance has ended. Location sharing has stopped.'
                        : 'Guidance has ended. Your location was not tracked in this demo.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onHome,
                label: const Text('Start a new trip'),
                icon: const Icon(Icons.arrow_forward_rounded),
                iconAlignment: IconAlignment.end,
              ),
            ),
            const SizedBox(height: 10),
            TextButton(onPressed: onHome, child: const Text('Done for now')),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
