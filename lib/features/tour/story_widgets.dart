import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme.dart';
import '../../core/api/api_client.dart';
import '../../shared/widgets.dart';
import '../trip/trip_state.dart';

/// "Source: Wikipedia" (or the hand-checked Menged guide) shown under a story.
class SourceChip extends StatelessWidget {
  const SourceChip({super.key, required this.wikipedia, this.url = ''});
  final bool wikipedia;
  final String url;
  @override
  Widget build(BuildContext c) => Semantics(
    label: wikipedia
        ? 'Source: Wikipedia${url.isEmpty ? '' : ', $url'}'
        : 'Story checked by the Menged team',
    child: Tag(
      wikipedia ? 'Source: Wikipedia' : 'Checked by Menged',
      icon: wikipedia ? Icons.menu_book_rounded : Icons.verified_outlined,
    ),
  );
}

/// The latest Tour-mode story, with "Tell me more" and "Skip".
class StoryCard extends ConsumerStatefulWidget {
  const StoryCard({super.key, required this.message});
  final TripMessage message;
  @override
  ConsumerState<StoryCard> createState() => _StoryCardState();
}

class _StoryCardState extends ConsumerState<StoryCard> {
  PlaceStory? more;
  bool loading = false;

  @override
  void didUpdateWidget(StoryCard old) {
    super.didUpdateWidget(old);
    if (old.message.placeId != widget.message.placeId) more = null;
  }

  Future<void> _more() async {
    setState(() => loading = true);
    try {
      final s = await ref.read(tripProvider.notifier).tellMore(widget.message);
      if (mounted) setState(() => more = s);
    } catch (_) {
      if (mounted) toast(context, 'Couldn’t load more about this place.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final m = widget.message;
    return Panel(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(
                Icons.account_balance_rounded,
                size: 44,
                filled: true,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('Tour · story', color: amber),
                    Text(m.place, style: Theme.of(c).textTheme.titleLarge),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            alignment: Alignment.topCenter,
            child: Semantics(
              liveRegion: true,
              child: Text(
                more?.long ?? m.body.replaceFirst('🏛 ', ''),
                style: const TextStyle(fontSize: 17, height: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SourceChip(wikipedia: m.fromWikipedia, url: m.sourceUrl),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (m.hasMore && more == null)
                FilledButton.tonalIcon(
                  onPressed: loading ? null : _more,
                  icon: loading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_stories_rounded, size: 20),
                  label: Text(
                    'Tell me more',
                    semanticsLabel: 'Tell me more about ${m.place}',
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => ref.read(tripProvider.notifier).skip(m),
                icon: const Icon(Icons.skip_next_rounded, size: 20),
                label: Text('Skip', semanticsLabel: 'Skip ${m.place}'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
