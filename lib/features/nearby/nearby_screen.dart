import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/settings/settings.dart';
import '../trip/trip_state.dart';
import '../../shared/widgets.dart';
import '../../core/api/api_client.dart';

class NearbyPlace {
  const NearbyPlace(this.name, this.distance, this.type, this.note);
  final String name, type, note;
  final int distance;
}

final nearbyProvider = Provider<List<NearbyPlace>>(
  (ref) => const [
    NearbyPlace(
      'Tomoca Coffee',
      120,
      'Coffee & a small bite',
      'A coffee stop along the way',
    ),
    NearbyPlace(
      'Addis Kitchen',
      240,
      'Ethiopian restaurant',
      'Traditional dishes and familiar favourites',
    ),
    NearbyPlace(
      'Green Garden Café',
      380,
      'Café & vegetarian',
      'A quiet place to take a break',
    ),
    NearbyPlace(
      'Habesha Restaurant',
      510,
      'Ethiopian restaurant',
      'A little taste of home',
    ),
    NearbyPlace(
      'Bole Bakery',
      650,
      'Bakery & coffee',
      'Something fresh for the road',
    ),
  ],
);

/// Real places near the live trip position, or null to fall back to samples.
final liveNearbyProvider = FutureProvider.autoDispose<List<NearbyPlace>?>((
  ref,
) async {
  final trip = ref.read(tripProvider);
  if (!trip.live || trip.lat == null) return null;
  try {
    final r = await ref.read(apiProvider).nearby(trip.lat!, trip.lon!);
    return [
      for (final p in r)
        NearbyPlace(p.name, p.meters ?? 0, switch (p.kind) {
          'cafe' => 'Café',
          'fast_food' => 'Fast food',
          null => 'Restaurant',
          final k =>
            '${k[0].toUpperCase()}${k.substring(1).replaceAll('_', ' ')}',
        }, p.detail),
    ];
  } catch (_) {
    return null;
  }
});

class NearbyScreen extends ConsumerWidget {
  const NearbyScreen({super.key, required this.onBack});
  final VoidCallback onBack;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final live = ref.watch(liveNearbyProvider);
    final real = live.value;
    final List<NearbyPlace> places = real ?? ref.watch(nearbyProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: const Text('Back to my trip'),
        ),
        const SizedBox(height: 20),
        const PageHeading(
          'A little something nearby.',
          'Restaurants and cafés, closest first.',
        ),
        if (live.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (real != null) ...[
          const Tag('Live · Near your location', icon: Icons.sensors_rounded),
          if (real.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Text(
                'Nothing close by right now. Try again a little further along.',
                style: TextStyle(color: secondary(c)),
              ),
            ),
        ] else ...[
          const Tag(
            'Sample places · Simulated distances',
            icon: Icons.science_outlined,
          ),
          const SizedBox(height: 20),
          Panel(
            color: soft(c),
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'These are example places for the demo. Live availability, distance, and accessibility have not been verified.',
                    style: TextStyle(color: secondary(c), fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        if (!live.isLoading)
          ...places.indexed.map((entry) {
            final (index, p) = entry;
            return Reveal(
              delay: index * 70,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Panel(
                  padding: const EdgeInsets.all(22),
                  child: LayoutBuilder(
                    builder: (c, b) => Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        SizedBox(
                          width: b.maxWidth > 600
                              ? b.maxWidth - 220
                              : b.maxWidth,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: soft(c),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    fontSize: 20,
                                    color: Theme.of(c).colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      style: Theme.of(c).textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      '${p.distance} m away · ${p.type}',
                                      style: TextStyle(
                                        color: secondary(c),
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      p.note,
                                      style: Theme.of(c).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await ref
                                .read(speechProvider)
                                .speak(
                                  '${p.name}, ${p.distance} metres away. ${p.type}.${real == null ? ' This is an example place.' : ''}',
                                  ref.read(settingsProvider),
                                  force: true,
                                );
                            if (c.mounted) {
                              toast(
                                c,
                                ok
                                    ? 'Place read aloud.'
                                    : 'Voice is unavailable. Place details are displayed on screen.',
                              );
                            }
                          },
                          icon: const Icon(Icons.volume_up_outlined, size: 20),
                          label: Text(
                            'Read aloud',
                            semanticsLabel: 'Read ${p.name} aloud',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Back to my trip'),
        ),
      ],
    );
  }
}
