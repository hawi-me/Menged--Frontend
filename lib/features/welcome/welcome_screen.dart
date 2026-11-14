import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/location/location_service.dart';
import '../../core/settings/settings.dart';
import '../../shared/widgets.dart';
import '../../app/theme.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});
  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeState();
}

class _WelcomeState extends ConsumerState<WelcomeScreen> {
  bool location = false, notifications = false, busy = false;
  @override
  Widget build(BuildContext c) {
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Brand(),
                  const SizedBox(height: 40),
                  LayoutBuilder(
                    builder: (c, box) {
                      final wide = box.maxWidth > 700;
                      return Flex(
                        direction: wide ? Axis.horizontal : Axis.vertical,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (wide)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  right: 60,
                                  top: 30,
                                ),
                                child: _intro(c),
                              ),
                            ),
                          if (!wide) ...[_intro(c), const SizedBox(height: 24)],
                          Flexible(
                            flex: wide ? 1 : 0,
                            child: Panel(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Eyebrow('Make it yours'),
                                  const SizedBox(height: 12),
                                  Text(
                                    'A good place to start.',
                                    style: Theme.of(c).textTheme.headlineMedium,
                                  ),
                                  const SizedBox(height: 24),
                                  DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    itemHeight: null,
                                    initialValue: settings.language,
                                    decoration: const InputDecoration(
                                      labelText: 'Guidance language',
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: 'English',
                                        child: Text('English'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'Amharic',
                                        child: Text('Amharic'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'Afaan Oromo',
                                        child: Text('Afaan Oromo'),
                                      ),
                                    ],
                                    onChanged: (v) {
                                      if (v != null) {
                                        ref
                                            .read(settingsProvider.notifier)
                                            .save(
                                              settings.copyWith(language: v),
                                            );
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Interface and demo updates are in English. Other voices require a supported speech engine.',
                                    style: Theme.of(c).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 12),
                                  SwitchListTile.adaptive(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text('Read updates aloud'),
                                    subtitle: const Text(
                                      'You can change this any time.',
                                    ),
                                    value: settings.voice,
                                    onChanged: (v) => ref
                                        .read(settingsProvider.notifier)
                                        .save(settings.copyWith(voice: v)),
                                  ),
                                  const Divider(),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'A little permission, a clear purpose.',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Location helps find your starting point. Notifications are reserved for future live-trip alerts. Both are optional for the demo.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: secondary(c),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  OutlinedButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () async {
                                            setState(() => busy = true);
                                            try {
                                              await LocationService().current();
                                              if (mounted) {
                                                setState(() => location = true);
                                              }
                                            } catch (e) {
                                              if (c.mounted) {
                                                toast(
                                                  c,
                                                  e.toString().replaceFirst(
                                                    'Exception: ',
                                                    '',
                                                  ),
                                                );
                                              }
                                            } finally {
                                              if (mounted) {
                                                setState(() => busy = false);
                                              }
                                            }
                                          },
                                    icon: Icon(
                                      location
                                          ? Icons.check_circle_outline
                                          : Icons.my_location_rounded,
                                    ),
                                    label: Text(
                                      location
                                          ? 'Location allowed'
                                          : busy
                                          ? 'Finding your location…'
                                          : 'Allow location',
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    onPressed: () async {
                                      try {
                                        final status = await Permission
                                            .notification
                                            .request();
                                        if (mounted) {
                                          setState(
                                            () => notifications =
                                                status.isGranted,
                                          );
                                        }
                                        if (c.mounted) {
                                          toast(
                                            c,
                                            status.isGranted
                                                ? 'Notifications allowed.'
                                                : 'Notifications are optional. Continue whenever you’re ready.',
                                          );
                                        }
                                      } catch (_) {
                                        if (c.mounted) {
                                          toast(
                                            c,
                                            'Notifications are not supported here. You can still try the demo.',
                                          );
                                        }
                                      }
                                    },
                                    icon: Icon(
                                      notifications
                                          ? Icons.check_circle_outline
                                          : Icons.notifications_none_rounded,
                                    ),
                                    label: Text(
                                      notifications
                                          ? 'Notifications allowed'
                                          : 'Allow notifications',
                                    ),
                                  ),
                                  const SizedBox(height: 28),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: () => ref
                                          .read(settingsProvider.notifier)
                                          .save(
                                            ref
                                                .read(settingsProvider)
                                                .copyWith(onboarded: true),
                                          ),
                                      icon: const Icon(
                                        Icons.arrow_forward_rounded,
                                      ),
                                      iconAlignment: IconAlignment.end,
                                      label: const Text('Let’s get started'),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Center(
                                    child: Text(
                                      'No account needed. Go at your own pace.',
                                      style: Theme.of(c).textTheme.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                  const Center(
                    child: Eyebrow(
                      'Built for independence. Designed for everyone.',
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

  Widget _intro(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Tag('A companion for the way', icon: Icons.spa_outlined),
      const SizedBox(height: 24),
      Text(
        'More confidence.\nEvery journey.',
        style: Theme.of(c).textTheme.displayLarge,
      ),
      const SizedBox(height: 20),
      Text(
        'You don’t need a map to find your way. Just clear words, a familiar voice, and a little guidance when it matters.',
        style: TextStyle(fontSize: 18, height: 1.8, color: secondary(c)),
      ),
      const SizedBox(height: 16),
      const Center(child: JourneyArt(size: 230)),
      const SizedBox(height: 10),
      Row(
        children: [
          Icon(
            Icons.accessibility_new_rounded,
            color: isDark(c) ? Colors.white : green,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Made to be heard. Easy to see.\nSimple to use.',
              style: TextStyle(fontSize: 14, height: 1.7),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
    ],
  );
}
