import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/settings/settings.dart';
import '../trip/trip_state.dart';
import '../../shared/widgets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<SettingsScreen> {
  late AppSettings draft;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    draft = ref.read(settingsProvider);
  }

  @override
  Widget build(BuildContext c) {
    final guidance = Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section(c, Icons.volume_up_outlined, 'A voice that feels right'),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            isExpanded: true,
            itemHeight: null,
            initialValue: draft.language,
            decoration: const InputDecoration(labelText: 'Guidance language'),
            items: const [
              'English',
              'Amharic',
              'Afaan Oromo',
            ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() => draft = draft.copyWith(language: v));
              }
            },
          ),
          const SizedBox(height: 8),
          Text(
            'The interface and sample updates are in English. Other voices depend on your device’s installed speech engine.',
            style: Theme.of(c).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Voice guidance'),
            subtitle: const Text('Read new updates aloud.'),
            value: draft.voice,
            onChanged: (v) => setState(() => draft = draft.copyWith(voice: v)),
          ),
          const Divider(),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Let my screen reader announce it'),
            subtitle: const Text(
              'Turns off app speech to avoid voices talking over one another.',
            ),
            value: draft.screenReader,
            onChanged: (v) =>
                setState(() => draft = draft.copyWith(screenReader: v)),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Voice speed',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '${(draft.speed * 2).toStringAsFixed(1)}×',
                style: TextStyle(
                  color: Theme.of(c).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            value: draft.speed,
            min: .25,
            max: .75,
            divisions: 10,
            label: '${(draft.speed * 2).toStringAsFixed(1)} times speed',
            semanticFormatterCallback: (v) =>
                '${(v * 2).toStringAsFixed(1)} times speed',
            onChanged: (v) => setState(() => draft = draft.copyWith(speed: v)),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 8,
            children: [
              Text('A little slower', style: Theme.of(c).textTheme.bodySmall),
              Text('A little faster', style: Theme.of(c).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: draft.screenReader
                ? null
                : () async {
                    final ok = await ref
                        .read(speechProvider)
                        .speak(
                          'You’re on your way. We’ll let you know when your destination is close.',
                          draft,
                          force: true,
                        );
                    if (c.mounted) {
                      toast(
                        c,
                        ok
                            ? 'Voice preview complete.'
                            : 'This voice is unavailable. Check your device’s speech settings.',
                      );
                    }
                  },
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Try this voice'),
          ),
        ],
      ),
    );
    final preferences = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section(
                c,
                Icons.notifications_none_rounded,
                'Just the right amount',
              ),
              const SizedBox(height: 12),
              Text(
                'Choose how much you’d like to hear.',
                style: TextStyle(color: secondary(c), fontSize: 14),
              ),
              const SizedBox(height: 16),
              RadioGroup<String>(
                groupValue: draft.alertLevel,
                onChanged: (v) {
                  if (v != null) {
                    setState(() => draft = draft.copyWith(alertLevel: v));
                  }
                },
                child: Column(
                  children:
                      [
                            ('Quiet', 'Only the essentials as you get close.'),
                            ('Normal', 'Key landmarks and arrival alerts.'),
                            (
                              'Chatty',
                              'Every update, for a little more context.',
                            ),
                          ]
                          .map(
                            (option) => RadioListTile<String>(
                              contentPadding: EdgeInsets.zero,
                              value: option.$1,
                              title: Text(
                                option.$1,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                option.$2,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
              const Divider(),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Gentle vibrations'),
                subtitle: const Text('Feel the updates, too.'),
                value: draft.vibration,
                onChanged: (v) =>
                    setState(() => draft = draft.copyWith(vibration: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section(c, Icons.contrast_rounded, 'Comfort for your eyes'),
              const SizedBox(height: 22),
              DropdownButtonFormField<ThemeMode>(
                isExpanded: true,
                itemHeight: null,
                initialValue: draft.theme,
                decoration: const InputDecoration(labelText: 'Appearance'),
                items: const [
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text('Follow device'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text('Light'),
                  ),
                  DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => draft = draft.copyWith(theme: v));
                  }
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Text follows your device’s font-size setting. All themes keep your updates clear and readable.',
                style: Theme.of(c).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          'Your journey. Your way.',
          'A few little things to make Menged feel like you.',
        ),
        LayoutBuilder(
          builder: (c, b) => b.maxWidth > 850
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: guidance),
                    const SizedBox(width: 24),
                    Expanded(child: preferences),
                  ],
                )
              : Column(
                  children: [guidance, const SizedBox(height: 22), preferences],
                ),
        ),
        const SizedBox(height: 26),
        Wrap(
          spacing: 20,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: saving
                  ? null
                  : () async {
                      setState(() => saving = true);
                      try {
                        await ref.read(settingsProvider.notifier).save(draft);
                        if (c.mounted) {
                          toast(c, 'All set. Your preferences are saved.');
                        }
                      } catch (_) {
                        if (c.mounted) {
                          toast(
                            c,
                            'Couldn’t save your preferences. Please try again.',
                          );
                        }
                      } finally {
                        if (mounted) setState(() => saving = false);
                      }
                    },
              icon: const Icon(Icons.check_rounded),
              label: Text(saving ? 'Saving…' : 'Save preferences'),
            ),
            Text(
              'A little more you. Every time you travel.',
              style: TextStyle(color: secondary(c), fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _section(BuildContext c, IconData icon, String title) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 23, color: Theme.of(c).colorScheme.primary),
      const SizedBox(width: 12),
      Expanded(child: Text(title, style: Theme.of(c).textTheme.titleLarge)),
    ],
  );
}
