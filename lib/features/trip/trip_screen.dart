import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/widgets.dart';
import '../../core/settings/settings.dart';
import 'trip_state.dart';
import '../tour/story_widgets.dart';
import '../tour/what_is_this.dart';
import '../../app/theme.dart';

class TripScreen extends ConsumerWidget {
  const TripScreen({super.key, required this.onHome, required this.onNearby});
  final VoidCallback onHome, onNearby;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final trip = ref.watch(tripProvider),
        controller = ref.read(tripProvider.notifier);
    final settings = ref.watch(settingsProvider);
    if (trip.status == TripStatus.idle) {
      return Column(
        children: [
          const SizedBox(height: 40),
          const JourneyArt(size: 240),
          const SizedBox(height: 20),
          Text(
            'A new journey is waiting.',
            style: Theme.of(c).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Choose where you’d like to go. We’ll be with you along the way.',
            style: TextStyle(color: secondary(c)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: onHome,
            icon: const Icon(Icons.arrow_forward_rounded),
            iconAlignment: IconAlignment.end,
            label: const Text('Plan a trip'),
          ),
        ],
      );
    }
    final primary = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          padding: const EdgeInsets.all(28),
          gradient: brandGradient,
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tag(
                  'Latest update',
                  icon: Icons.graphic_eq_rounded,
                  color: Colors.white.withValues(alpha: .14),
                ),
                const SizedBox(height: 24),
                Semantics(
                  liveRegion: true,
                  header: true,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, .15),
                          end: Offset.zero,
                        ).animate(a),
                        child: child,
                      ),
                    ),
                    child: Text(
                      trip.latest,
                      key: ValueKey(trip.latest),
                      style: Theme.of(c).textTheme.headlineLarge?.copyWith(
                        height: 1.3,
                        fontSize: 36,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  settings.screenReader
                      ? 'Your screen reader announces updates.'
                      : settings.voice
                      ? 'Voice guidance is on.'
                      : 'Voice guidance is off. Text updates stay here.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .7),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),
                Semantics(
                  label:
                      'Journey ${(trip.progress * 100).round()} percent complete',
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: trip.progress),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 8,
                      color: mint,
                      borderRadius: BorderRadius.circular(8),
                      backgroundColor: Colors.white.withValues(alpha: .15),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 40,
                  runSpacing: 14,
                  children: [
                    _stat(
                      c,
                      '${trip.minutes} min',
                      'Time left',
                      Icons.schedule_outlined,
                    ),
                    _stat(
                      c,
                      '${trip.distance} km',
                      'Distance left',
                      Icons.straighten_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (trip.currentStory != null) ...[
          const SizedBox(height: 22),
          StoryCard(message: trip.currentStory!),
        ],
        const SizedBox(height: 22),
        ActionTile(
          icon: Icons.travel_explore_rounded,
          title: 'What is this?',
          subtitle: 'Point your phone and hear what’s in front of you',
          onTap: () => showWhatIsThis(c),
        ),
        const SizedBox(height: 12),
        ActionTile(
          icon: Icons.my_location_rounded,
          title: 'Where am I?',
          subtitle: 'Your current street and landmark',
          onTap: () => _where(c, ref),
        ),
        const SizedBox(height: 12),
        ActionTile(
          icon: Icons.restaurant_outlined,
          title: 'Nearby restaurants',
          subtitle: 'Find a little something along the way',
          onTap: onNearby,
        ),
        const SizedBox(height: 12),
        ActionTile(
          icon: Icons.replay_rounded,
          title: 'Repeat last update',
          subtitle: 'Hear that one more time',
          onTap: () async {
            final spoken = await controller.repeat();
            if (c.mounted) {
              toast(
                c,
                spoken
                    ? 'Last update read aloud.'
                    : settings.screenReader
                    ? 'Your screen reader can read the latest update above.'
                    : 'Voice is unavailable. Your latest update is shown above.',
              );
            }
          },
        ),
        const SizedBox(height: 30),
        OutlinedButton.icon(
          onPressed: () => _stop(c, ref),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(c).colorScheme.error,
            side: BorderSide(
              color: Theme.of(c).colorScheme.error.withValues(alpha: .5),
            ),
          ),
          icon: const Icon(Icons.stop_circle_outlined),
          label: const Text('Stop trip'),
        ),
        const SizedBox(height: 10),
        Text(
          'You’re in control. End your trip whenever you need.',
          textAlign: TextAlign.center,
          style: Theme.of(c).textTheme.bodySmall,
        ),
      ],
    );
    final history = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Your route'),
              const SizedBox(height: 18),
              _route(c, Icons.trip_origin_rounded, 'From', trip.from),
              const SizedBox(height: 16),
              _route(c, Icons.location_on_outlined, 'To', trip.to),
              if (trip.street != null) ...[
                const SizedBox(height: 16),
                _route(c, Icons.signpost_outlined, 'Now on', trip.street!),
              ],
              if (!trip.live) ...[
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 10),
                const Text(
                  'Practice makes familiar.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'This is a simulated trip. You can pause it or skip to the next update.',
                  style: TextStyle(fontSize: 13, color: secondary(c)),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: controller.pause,
                      icon: Icon(
                        trip.paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        size: 18,
                      ),
                      label: Text(trip.paused ? 'Resume' : 'Pause'),
                    ),
                    OutlinedButton.icon(
                      onPressed: controller.advance,
                      icon: const Icon(Icons.skip_next_rounded, size: 18),
                      label: const Text('Next update'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text('Earlier updates', style: Theme.of(c).textTheme.titleLarge),
        const SizedBox(height: 16),
        if (trip.messages.length < 2)
          Text(
            'One step at a time. Your earlier updates will appear here.',
            style: TextStyle(fontSize: 14, color: secondary(c)),
          )
        else
          ...trip.messages
              .skip(1)
              .map(
                (m) => Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: Theme.of(
                            c,
                          ).colorScheme.primary.withValues(alpha: .5),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.text, style: const TextStyle(fontSize: 14)),
                            const SizedBox(height: 5),
                            Text(
                              '${m.time.hour.toString().padLeft(2, '0')}:${m.time.minute.toString().padLeft(2, '0')}',
                              style: Theme.of(c).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          trip.tour ? 'Enjoy the tour.' : 'You’re on your way.',
          trip.tour
              ? 'We’ll tell you about the places you pass.'
              : 'We’ll keep you in the know, one update at a time.',
          trailing: Tag(
            trip.simulated
                ? 'Demo tour · simulated walk'
                : trip.tour && trip.live
                ? 'Live tour · following your location'
                : trip.live
                ? 'Live · following your location'
                : trip.paused
                ? 'Demo paused'
                : 'Demo trip in progress',
            icon: trip.tour
                ? Icons.account_balance_rounded
                : trip.live
                ? Icons.sensors_rounded
                : trip.paused
                ? Icons.pause_rounded
                : Icons.circle,
          ),
        ),
        LayoutBuilder(
          builder: (c, b) => b.maxWidth > 850
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: primary),
                    const SizedBox(width: 28),
                    Expanded(flex: 4, child: history),
                  ],
                )
              : Column(
                  children: [primary, const SizedBox(height: 32), history],
                ),
        ),
      ],
    );
  }

  Widget _stat(BuildContext c, String value, String label, IconData icon) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: mint, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: Theme.of(
                  c,
                ).textTheme.headlineMedium?.copyWith(color: Colors.white),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: .7),
                ),
              ),
            ],
          ),
        ],
      );
  Future<void> _where(BuildContext c, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final text = ref.read(tripProvider.notifier).whereAmI();
    await showDialog<void>(
      context: c,
      builder: (d) => AlertDialog(
        icon: const IconBadge(Icons.my_location_rounded, size: 56),
        title: const Text('Here’s where you are'),
        content: FutureBuilder<String>(
          future: text,
          builder: (_, snap) => snap.hasData
              ? Text(snap.data!)
              : const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () async => ref
                .read(speechProvider)
                .speak(await text, settings, force: true),
            child: const Text('Read aloud'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Widget _route(BuildContext c, IconData icon, String label, String value) =>
      Row(
        children: [
          Icon(icon, size: 21, color: Theme.of(c).colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(c).textTheme.bodySmall),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      );
  Future<void> _stop(BuildContext c, WidgetRef ref) async {
    final stop = await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: const Text('End this trip?'),
        content: const Text(
          'Your guidance will stop. You can start a new trip whenever you’re ready.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Keep going'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
              foregroundColor: Theme.of(c).colorScheme.onError,
            ),
            child: const Text('Yes, stop trip'),
          ),
        ],
      ),
    );
    if (stop == true && c.mounted) {
      ref.read(tripProvider.notifier).stop();
      onHome();
    }
  }
}
