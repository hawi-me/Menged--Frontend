import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme.dart';
import '../../core/api/api_client.dart';
import '../../core/location/location_service.dart';
import '../../shared/widgets.dart';
import '../trip/trip_state.dart';

/// GET /v1/tours. Empty list when offline, so the home screen still works.
final toursProvider = FutureProvider<List<Tour>>((ref) async {
  try {
    return await ref.read(apiProvider).tours();
  } catch (_) {
    return const [];
  }
});

class ToursSection extends ConsumerWidget {
  const ToursSection({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final tours = ref.watch(toursProvider);
    final list = tours.value ?? const <Tour>[];
    if (tours.isLoading) {
      return const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Guided walking tours',
                style: Theme.of(c).textTheme.titleLarge,
              ),
            ),
            const Tag('New', icon: Icons.auto_awesome_rounded),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Hear the city’s stories as you walk.',
          style: TextStyle(fontSize: 14, color: secondary(c)),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 176,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (c, i) => _TourCard(tour: list[i], index: i),
          ),
        ),
      ],
    );
  }
}

class _TourCard extends StatelessWidget {
  const _TourCard({required this.tour, required this.index});
  final Tour tour;
  final int index;
  static const _gradients = [
    brandGradient,
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFB5651D), Color(0xFF7A3E12)],
    ),
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF3D5A98), Color(0xFF1F2F5C)],
    ),
  ];
  @override
  Widget build(BuildContext c) => SizedBox(
    width: 250,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: _gradients[index % _gradients.length],
        borderRadius: BorderRadius.circular(22),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => showTourSheet(c, tour),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.account_balance_rounded, color: mint),
                  const Spacer(),
                  Text(
                    tour.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tour.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: .8),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${tour.stops.length} stops · ${(tour.distanceM / 1000).toStringAsFixed(1)} km · ~${tour.minutes} min',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> showTourSheet(BuildContext c, Tour tour) =>
    showModalBottomSheet<void>(
      context: c,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _TourSheet(tour: tour),
    );

class _TourSheet extends ConsumerStatefulWidget {
  const _TourSheet({required this.tour});
  final Tour tour;
  @override
  ConsumerState<_TourSheet> createState() => _TourSheetState();
}

class _TourSheetState extends ConsumerState<_TourSheet> {
  String? busy;

  Future<void> _start({required bool demo}) async {
    final t = widget.tour;
    setState(() => busy = demo ? 'demo' : 'live');
    try {
      final trips = ref.read(tripProvider.notifier);
      if (demo) {
        await trips.startSimulatedTour(t);
      } else {
        final p = await LocationService().accurate();
        await trips.startLive(
          destination: null,
          query: t.title,
          start: p,
          tourId: t.id,
        );
      }
      if (!mounted) return;
      Navigator.pop(context); // the shell opens the trip page on its own
    } catch (e) {
      if (mounted) {
        toast(
          context,
          '$e'.startsWith('Exception: ')
              ? '$e'.substring(11)
              : 'Couldn’t start the tour. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  @override
  Widget build(BuildContext c) {
    final t = widget.tour;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .85,
      maxChildSize: .95,
      builder: (_, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        children: [
          Text(t.title, style: Theme.of(c).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(t.summary, style: TextStyle(color: secondary(c))),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Tag('${t.stops.length} stops', icon: Icons.place_outlined),
              Tag(
                '${(t.distanceM / 1000).toStringAsFixed(1)} km walk',
                icon: Icons.directions_walk_rounded,
              ),
              Tag('~${t.minutes} min', icon: Icons.schedule_rounded),
            ],
          ),
          const SizedBox(height: 22),
          for (final (i, s) in t.stops.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        gradient: brandGradient,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (i < t.stops.length - 1)
                      Container(
                        width: 2,
                        height: 64,
                        color: Theme.of(c).dividerColor,
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.story,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: secondary(c)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: busy != null ? null : () => _start(demo: false),
            icon: busy == 'live'
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.directions_walk_rounded),
            label: const Text('Start walking tour'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: busy != null ? null : () => _start(demo: true),
            icon: busy == 'demo'
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.headphones_rounded),
            label: const Text('Hear a demo walk from here'),
          ),
          const SizedBox(height: 10),
          Text(
            'The walking tour follows your location and tells each story as you reach it. The demo simulates the walk, so you can listen from anywhere.',
            textAlign: TextAlign.center,
            style: Theme.of(c).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
