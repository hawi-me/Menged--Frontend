import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme.dart';
import '../../core/location/location_service.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/settings/settings.dart';
import '../../shared/widgets.dart';

/// One-step setup: every choice on one screen, one button to finish.
/// Saving also syncs language, voice and default mode to the server.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});
  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeState();
}

class _WelcomeState extends ConsumerState<WelcomeScreen> {
  late AppSettings draft = ref.read(settingsProvider);
  bool busy = false;

  Future<void> _finish() async {
    setState(() => busy = true);
    // Permissions are asked once here, but never block setup.
    const wait = Duration(seconds: 30);
    try {
      await LocationService().requestPermission().timeout(wait);
    } catch (_) {}
    try {
      await NotificationService.instance.requestPermission().timeout(wait);
    } catch (_) {}
    await ref
        .read(settingsProvider.notifier)
        .save(draft.copyWith(onboarded: true));
  }

  @override
  Widget build(BuildContext c) {
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [soft(c), Theme.of(c).scaffoldBackgroundColor],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Brand(),
                    const SizedBox(height: 28),
                    Reveal(
                      child: Text(
                        'More confidence.\nEvery journey.',
                        style: Theme.of(
                          c,
                        ).textTheme.displayLarge?.copyWith(fontSize: 40),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Reveal(
                      delay: 80,
                      child: Text(
                        'Clear words, a familiar voice, and stories about the city. Set it up once.',
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.6,
                          color: secondary(c),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Reveal(delay: 160, child: _setup(c)),
                    const SizedBox(height: 22),
                    Center(
                      child: Text(
                        'No account needed. Change anything later in Settings.',
                        textAlign: TextAlign.center,
                        style: Theme.of(c).textTheme.bodySmall,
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

  Widget _setup(BuildContext c) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Eyebrow('1 · Language'),
        const SizedBox(height: 10),
        SegmentedButton<String>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(minimumSize: const Size(48, 52)),
          segments: const [
            ButtonSegment(value: 'English', label: Text('English')),
            ButtonSegment(value: 'Amharic', label: Text('አማርኛ')),
          ],
          selected: {draft.language == 'Amharic' ? 'Amharic' : 'English'},
          onSelectionChanged: (v) =>
              setState(() => draft = draft.copyWith(language: v.first)),
        ),
        const SizedBox(height: 24),
        const Eyebrow('2 · How should we guide you?'),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _ModeCard(
                selected: !draft.tour,
                icon: Icons.directions_walk_rounded,
                title: 'Commute',
                body: 'Short, clear updates to get you there.',
                onTap: () =>
                    setState(() => draft = draft.copyWith(mode: 'commute')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ModeCard(
                selected: draft.tour,
                icon: Icons.account_balance_rounded,
                title: 'Tour',
                body: 'Stories about the places you pass.',
                onTap: () =>
                    setState(() => draft = draft.copyWith(mode: 'tour')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Eyebrow('3 · Voice'),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Read updates aloud'),
          subtitle: const Text('Works with your screen reader too.'),
          value: draft.voice,
          onChanged: (v) => setState(() => draft = draft.copyWith(voice: v)),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: busy ? null : _finish,
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.arrow_forward_rounded),
          iconAlignment: IconAlignment.end,
          label: const Text('Let’s get started'),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shield_outlined, size: 14, color: secondary(c)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'We’ll ask for location and notifications. Both are optional.',
                style: Theme.of(c).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });
  final bool selected;
  final IconData icon;
  final String title, body;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext c) => Semantics(
    selected: selected,
    button: true,
    label: '$title mode. $body',
    excludeSemantics: true,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        gradient: selected ? brandGradient : null,
        color: selected ? null : soft(c),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      color: selected ? mint : Theme.of(c).colorScheme.primary,
                    ),
                    const Spacer(),
                    if (selected)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: selected
                        ? Colors.white.withValues(alpha: .85)
                        : secondary(c),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
