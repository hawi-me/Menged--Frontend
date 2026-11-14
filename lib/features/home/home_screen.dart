import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/settings/settings.dart';
import '../../core/location/location_service.dart';
import '../trip/trip_state.dart';
import '../../shared/widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.onTrip});
  final VoidCallback onTrip;
  @override
  ConsumerState<HomeScreen> createState() => _HomeState();
}

class _HomeState extends ConsumerState<HomeScreen> {
  final from = TextEditingController(text: 'Current location'),
      to = TextEditingController();
  final form = GlobalKey<FormState>();
  bool locating = false;
  @override
  void dispose() {
    from.dispose();
    to.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final settings = ref.watch(settingsProvider),
        recent = ref.watch(recentTripsProvider);
    final trip = ref.watch(tripProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('A little guidance, wherever you go'),
        const SizedBox(height: 14),
        Text('Where are we going?', style: Theme.of(c).textTheme.headlineLarge),
        const SizedBox(height: 10),
        Text(
          'Familiar places. New possibilities. Let’s take the next step.',
          style: TextStyle(fontSize: 16, color: secondary(c)),
        ),
        const SizedBox(height: 30),
        if (trip.status == TripStatus.active) ...[
          ActionTile(
            icon: Icons.route_rounded,
            title: 'Your trip is still in progress',
            subtitle: 'Continue to ${trip.to}',
            onTap: widget.onTrip,
          ),
          const SizedBox(height: 24),
        ],
        LayoutBuilder(
          builder: (c, box) {
            final wide = box.maxWidth > 850;
            final main = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Panel(
                  child: Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: soft(c),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.route_outlined,
                                color: Theme.of(c).colorScheme.primary,
                                size: 21,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Plan your journey',
                                style: Theme.of(c).textTheme.titleLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 26),
                        TextFormField(
                          controller: from,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'From',
                            prefixIcon: const Icon(
                              Icons.trip_origin_rounded,
                              size: 20,
                            ),
                            suffixIcon: IconButton(
                              tooltip: 'Use my current location',
                              onPressed: locating ? null : _locate,
                              icon: locating
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.my_location_rounded,
                                      size: 20,
                                    ),
                            ),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Enter your starting place.'
                              : null,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 27,
                            top: 5,
                            bottom: 5,
                          ),
                          child: Text(
                            '·\n·',
                            style: TextStyle(
                              height: .7,
                              fontSize: 14,
                              color: secondary(c),
                            ),
                          ),
                        ),
                        TextFormField(
                          controller: to,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _confirm(),
                          decoration: InputDecoration(
                            labelText: 'To',
                            hintText: 'A place you’d like to go',
                            prefixIcon: const Icon(
                              Icons.location_on_outlined,
                              size: 22,
                            ),
                            suffixIcon: IconButton(
                              tooltip: 'Clear destination',
                              onPressed: () => to.clear(),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Where would you like to go?'
                              : v.trim().toLowerCase() ==
                                    from.text.trim().toLowerCase()
                              ? 'Choose a different destination.'
                              : null,
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: trip.status == TripStatus.active
                                ? widget.onTrip
                                : _confirm,
                            label: Text(
                              trip.status == TripStatus.active
                                  ? 'Return to my trip'
                                  : 'Start my trip',
                            ),
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 20,
                            ),
                            iconAlignment: IconAlignment.end,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.shield_outlined,
                              size: 14,
                              color: secondary(c),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Demo trip · No location tracking',
                                style: Theme.of(c).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Your familiar places',
                        style: Theme.of(c).textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.bookmark_border_rounded, size: 20),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'One tap closer to the places that matter.',
                  style: TextStyle(fontSize: 14, color: secondary(c)),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (c, b) => Flex(
                    direction: b.maxWidth < 400
                        ? Axis.vertical
                        : Axis.horizontal,
                    children: [
                      Flexible(
                        flex: b.maxWidth < 400 ? 0 : 1,
                        child: _saved(
                          c,
                          'Home',
                          settings.home,
                          Icons.home_outlined,
                        ),
                      ),
                      SizedBox(width: 14, height: b.maxWidth < 400 ? 12 : 0),
                      Flexible(
                        flex: b.maxWidth < 400 ? 0 : 1,
                        child: _saved(
                          c,
                          'Work',
                          settings.work,
                          Icons.work_outline_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                Text(
                  'Recent journeys',
                  style: Theme.of(c).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                if (recent.isEmpty)
                  Panel(
                    padding: const EdgeInsets.all(22),
                    child: Row(
                      children: [
                        Icon(Icons.history_rounded, color: secondary(c)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Your next journey starts a story.',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                'Completed demo trips will appear here.',
                                style: TextStyle(
                                  color: secondary(c),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...recent.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ActionTile(
                        icon: Icons.history_rounded,
                        title: r.to,
                        subtitle:
                            'From ${r.from} · ${r.date.day}/${r.date.month} · Demo',
                        onTap: () {
                          from.text = r.from;
                          to.text = r.to;
                          _confirm();
                        },
                      ),
                    ),
                  ),
              ],
            );
            final side = _side(c, settings);
            return wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: main),
                      const SizedBox(width: 28),
                      Expanded(flex: 4, child: side),
                    ],
                  )
                : Column(children: [main, const SizedBox(height: 28), side]);
          },
        ),
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border_rounded, size: 14, color: secondary(c)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'A calmer way to get there. Built around you.',
                style: Theme.of(c).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _side(BuildContext c, AppSettings settings) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel(
        color: soft(c),
        padding: const EdgeInsets.all(26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Eyebrow('Go with a little more confidence'),
            const Center(child: JourneyArt(size: 210)),
            Text(
              'We’ll take it\none update at a time.',
              style: Theme.of(c).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'No busy maps. No second-guessing. Just the information you need, right when you need it.',
              style: TextStyle(fontSize: 14, height: 1.8, color: secondary(c)),
            ),
            const SizedBox(height: 22),
            _benefit(
              c,
              Icons.volume_up_outlined,
              'Guidance you can hear',
              'Every update can be read aloud.',
            ),
            const SizedBox(height: 18),
            _benefit(
              c,
              Icons.vibration_rounded,
              'A gentle heads-up',
              'Feel when your stop is getting close.',
            ),
            const SizedBox(height: 18),
            _benefit(
              c,
              Icons.accessibility_new_rounded,
              'Made for everyone',
              'Large text. Clear, simple controls.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Panel(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.science_outlined,
                  size: 20,
                  color: Theme.of(c).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Take a practice trip',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Try the full experience with a simulated journey. No need to leave your seat.',
              style: TextStyle(fontSize: 13, color: secondary(c)),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () {
                from.text = 'Meskel Square';
                to.text = 'Bole Medhanialem';
                _confirm();
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text('Try the demo')),
                  SizedBox(width: 10),
                  Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
  Widget _benefit(
    BuildContext c,
    IconData icon,
    String title,
    String subtitle,
  ) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 21, color: Theme.of(c).colorScheme.primary),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 3),
            Text(subtitle, style: TextStyle(fontSize: 12, color: secondary(c))),
          ],
        ),
      ),
    ],
  );
  Widget _saved(BuildContext c, String name, String address, IconData icon) =>
      Material(
        color: Theme.of(c).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: address.isEmpty
              ? () => _editPlace(name, address)
              : () {
                  to.text = address;
                },
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 6, 16),
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(c).dividerColor),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(icon, color: Theme.of(c).colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        address.isEmpty ? 'Add a place' : address,
                        style: TextStyle(color: secondary(c), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit $name',
                  onPressed: () => _editPlace(name, address),
                  icon: Icon(
                    address.isEmpty ? Icons.add_rounded : Icons.edit_outlined,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  Future<void> _editPlace(String name, String address) async {
    final controller = TextEditingController(text: address);
    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('$name, just a tap away'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Place name',
            hintText: 'e.g. Bole Medhanialem',
          ),
          onSubmitted: (v) {
            if (v.trim().isNotEmpty) Navigator.pop(c, v.trim());
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(c, controller.text.trim());
              }
            },
            child: const Text('Save place'),
          ),
        ],
      ),
    );
    if (result != null && mounted) {
      final s = ref.read(settingsProvider);
      await ref
          .read(settingsProvider.notifier)
          .save(
            name == 'Home'
                ? s.copyWith(home: result)
                : s.copyWith(work: result),
          );
      if (mounted) toast(context, '$name saved.');
    }
    // Dialog route can still be animating after its future completes.
    Future<void>.delayed(const Duration(milliseconds: 400), controller.dispose);
  }

  Future<void> _locate() async {
    setState(() => locating = true);
    try {
      final p = await LocationService().current();
      if (mounted) {
        from.text =
            '${p.latitude.toStringAsFixed(4)}, ${p.longitude.toStringAsFixed(4)}';
        toast(
          context,
          'Starting point found. Demo trips do not track your location.',
        );
      }
    } catch (e) {
      if (mounted) toast(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> _confirm() async {
    if (ref.read(tripProvider).status == TripStatus.active) {
      widget.onTrip();
      return;
    }
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final origin = from.text.trim() == 'Current location'
        ? 'Meskel Square'
        : from.text.trim();
    final destination = to.text.trim();
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ready for a practice trip?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Tag('Simulated journey', icon: Icons.science_outlined),
            const SizedBox(height: 20),
            Text(
              '$origin to $destination',
              style: Theme.of(c).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            const Text(
              '25 simulated minutes · 5.2 km\nThe demo plays in about 72 seconds. These are sample updates, not real directions.',
            ),
            if (from.text.trim() == 'Current location') ...[
              const SizedBox(height: 12),
              const Text(
                'For this demo, your starting point is Meskel Square.',
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Change'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Start demo trip'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      ref.read(tripProvider.notifier).start(origin, destination);
      widget.onTrip();
    }
  }
}
