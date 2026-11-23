import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../app/theme.dart';
import '../../core/api/api_client.dart';
import '../tour/tours_section.dart';
import '../tour/what_is_this.dart';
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
  bool locating = false, searching = false, starting = false;
  Timer? _debounce;
  List<ApiPlace> suggestions = [];
  ApiPlace? picked;
  Position? here;

  void _onDestChanged(String v) {
    picked = null;
    _debounce?.cancel();
    if (v.trim().length < 2) {
      setState(() => suggestions = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      setState(() => searching = true);
      try {
        final r = await ref.read(apiProvider).search(v.trim());
        if (mounted && to.text.trim() == v.trim()) {
          setState(() => suggestions = r);
        }
      } catch (_) {
        if (mounted) setState(() => suggestions = []);
      } finally {
        if (mounted) setState(() => searching = false);
      }
    });
  }

  Widget _modePicker(BuildContext c, AppSettings settings) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'How should we guide you?',
        style: Theme.of(c).textTheme.titleMedium,
      ),
      const SizedBox(height: 10),
      SegmentedButton<String>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(48, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        segments: const [
          ButtonSegment(
            value: 'commute',
            icon: Icon(Icons.directions_walk_rounded),
            label: Text('Commute'),
          ),
          ButtonSegment(
            value: 'tour',
            icon: Icon(Icons.account_balance_rounded),
            label: Text('Tour'),
          ),
        ],
        selected: {settings.mode},
        onSelectionChanged: (v) => ref
            .read(settingsProvider.notifier)
            .save(settings.copyWith(mode: v.first)),
      ),
      const SizedBox(height: 8),
      Text(
        settings.tour
            ? 'Stories about the places you pass, on top of your updates.'
            : 'Short, clear updates. Just what you need to get there.',
        style: Theme.of(c).textTheme.bodySmall,
      ),
    ],
  );

  Widget _suggestions(BuildContext c) => AnimatedSize(
    duration: const Duration(milliseconds: 220),
    curve: Curves.easeOutCubic,
    child: suggestions.isEmpty
        ? const SizedBox(width: double.infinity)
        : Container(
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: Theme.of(c).colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Theme.of(c).dividerColor),
            ),
            child: Column(
              children: [
                for (final p in suggestions)
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    leading: const IconBadge(Icons.place_rounded, size: 38),
                    title: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: p.detail.isEmpty
                        ? null
                        : Text(
                            p.detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: secondary(c)),
                          ),
                    onTap: () => setState(() {
                      to.text = p.name;
                      picked = p;
                      suggestions = [];
                    }),
                  ),
              ],
            ),
          ),
  );

  @override
  void dispose() {
    _debounce?.cancel();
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
        Reveal(
          child: Panel(
            gradient: brandGradient,
            padding: const EdgeInsets.fromLTRB(28, 30, 28, 30),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  right: -30,
                  top: -40,
                  child: ExcludeSemantics(
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: mint.withValues(alpha: .12),
                      ),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow('A little guidance, wherever you go', color: mint),
                    const SizedBox(height: 14),
                    Text(
                      'Where are we going?',
                      style: Theme.of(
                        c,
                      ).textTheme.headlineLarge?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Familiar places. New possibilities. Let’s take the next step.',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withValues(alpha: .8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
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
                          onChanged: _onDestChanged,
                          onFieldSubmitted: (_) => _confirm(),
                          decoration: InputDecoration(
                            labelText: 'To',
                            hintText: 'A place you’d like to go',
                            prefixIcon: const Icon(
                              Icons.location_on_outlined,
                              size: 22,
                            ),
                            suffixIcon: searching
                                ? const Padding(
                                    padding: EdgeInsets.all(15),
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : IconButton(
                                    tooltip: 'Clear destination',
                                    onPressed: () => setState(() {
                                      to.clear();
                                      picked = null;
                                      suggestions = [];
                                    }),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                  ),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Where would you like to go?'
                              : v.trim().toLowerCase() ==
                                    from.text.trim().toLowerCase()
                              ? 'Choose a different destination.'
                              : null,
                        ),
                        _suggestions(c),
                        const SizedBox(height: 20),
                        _modePicker(c, settings),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: starting
                                ? null
                                : trip.status == TripStatus.active
                                ? widget.onTrip
                                : _confirm,
                            label: Text(
                              trip.status == TripStatus.active
                                  ? 'Return to my trip'
                                  : 'Start my trip',
                            ),
                            icon: starting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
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
                                'Location is used only during a live trip',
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
                const ToursSection(),
                const SizedBox(height: 16),
                ActionTile(
                  icon: Icons.travel_explore_rounded,
                  title: 'What is this?',
                  subtitle:
                      'Point your phone at a building and hear what it is',
                  onTap: () => showWhatIsThis(c),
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
                                'Completed trips will appear here.',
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
                            'From ${r.from} · ${r.date.day}/${r.date.month}',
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
      final p = await LocationService().accurate(
        wait: const Duration(seconds: 8),
      );
      here = p;
      var label = 'Current location';
      try {
        label = await ref.read(apiProvider).where(p.latitude, p.longitude);
      } catch (_) {}
      if (mounted) {
        from.text = label.length > 60 ? 'Current location' : label;
        toast(context, 'Starting point found.');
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
    final destination = to.text.trim();
    final origin = from.text.trim() == 'Current location'
        ? 'Meskel Square'
        : from.text.trim();
    final choice = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const IconBadge(Icons.route_rounded, size: 56, filled: true),
        title: const Text('Ready to go?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('To $destination', style: Theme.of(c).textTheme.titleLarge),
            if (picked?.detail.isNotEmpty ?? false) ...[
              const SizedBox(height: 4),
              Text(picked!.detail, style: Theme.of(c).textTheme.bodySmall),
            ],
            const SizedBox(height: 16),
            const Text(
              'A live trip follows your real location and sends real updates. A practice trip simulates the journey in about 72 seconds.',
            ),
          ],
        ),
        actionsOverflowButtonSpacing: 8,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Change'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(c, 'demo'),
            child: const Text('Start demo trip'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(c, 'live'),
            icon: const Icon(Icons.sensors_rounded, size: 18),
            label: const Text('Start live trip'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'demo') {
      ref.read(tripProvider.notifier).start(origin, destination);
      widget.onTrip();
      return;
    }
    setState(() => starting = true);
    try {
      final position = await LocationService().accurate();
      await ref
          .read(tripProvider.notifier)
          .startLive(destination: picked, query: destination, start: position);
      widget.onTrip();
    } catch (e) {
      if (mounted) {
        toast(
          context,
          e is Exception && e.toString().startsWith('Exception: ')
              ? e.toString().replaceFirst('Exception: ', '')
              : 'Couldn’t start a live trip. Check your connection, or try a practice trip.',
        );
      }
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }
}
