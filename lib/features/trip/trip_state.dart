import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/settings/settings.dart';
import '../../core/haptics/haptics_service.dart';
import '../../core/speech/speech_service.dart';
import '../../core/api/api_client.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/location/location_service.dart';
import 'package:geolocator/geolocator.dart';

final speechProvider = Provider((ref) {
  final service = SpeechService();
  ref.onDispose(service.stop);
  ref.listen(settingsProvider, (previous, next) {
    if (!next.voice || next.screenReader) unawaited(service.stop());
  });
  return service;
});
final tripProvider = NotifierProvider<TripController, TripState>(
  TripController.new,
);
final recentTripsProvider =
    NotifierProvider<RecentTripsController, List<RecentTrip>>(
      RecentTripsController.new,
    );

enum TripStatus { idle, active, arrived }

class TripMessage {
  const TripMessage(
    this.text,
    this.time,
    this.kind, {
    this.type = 'update',
    this.params = const {},
  });
  final String text, type;
  final DateTime time;
  final AlertKind kind;
  final Map<String, dynamic> params;

  /// A Tour-mode story about a place (has "Tell me more" / "Skip").
  bool get isStory => type == 'tour_story' || type == 'tour_story_near';
  int? get placeId => (params['place_id'] as num?)?.toInt();
  String get place => params['place'] as String? ?? '';
  bool get hasMore => params['has_more'] == true;
  bool get fromWikipedia => params['source'] == 'wikipedia';
  String get sourceUrl => params['source_url'] as String? ?? '';

  /// Text without the trailing "— Source: Wikipedia" line (shown as a credit chip).
  String get body => text.split('\n— ').first;
}

class TripState {
  const TripState({
    this.status = TripStatus.idle,
    this.from = '',
    this.to = '',
    this.step = 0,
    this.messages = const [],
    this.paused = false,
    this.live = false,
    this.tripId,
    this.distanceLeftM,
    this.timeLeftS,
    this.totalM,
    this.street,
    this.lat,
    this.lon,
    this.mode = 'commute',
    this.simulated = false,
    this.tourId,
    this.skipped = const {},
  });
  final TripStatus status;
  final String mode;
  final bool simulated;
  final String? tourId;

  /// Story place ids the user skipped (their cards collapse).
  final Set<int> skipped;
  bool get tour => mode == 'tour';
  TripMessage? get currentStory {
    for (final m in messages.take(3)) {
      if (m.isStory && !skipped.contains(m.placeId)) return m;
    }
    return null;
  }

  final String from, to;
  final int step;
  final List<TripMessage> messages;
  final bool paused, live;
  final int? tripId;
  final double? distanceLeftM, timeLeftS, totalM, lat, lon;
  final String? street;
  int get minutes =>
      live ? ((timeLeftS ?? 0) / 60).ceil() : [25, 20, 14, 8, 3, 1, 0][step];
  String get distance => live
      ? ((distanceLeftM ?? 0) / 1000).toStringAsFixed(1)
      : ['5.2', '4.3', '3.1', '1.8', '0.6', '0.2', '0'][step];
  double get progress {
    if (!live) return step / 6;
    if (status == TripStatus.arrived) return 1;
    if (totalM == null || totalM == 0 || distanceLeftM == null) return 0;
    return (1 - distanceLeftM! / totalM!).clamp(0, 1).toDouble();
  }

  String get latest =>
      messages.isEmpty ? 'Ready when you are.' : messages.first.text;
  TripState copyWith({
    TripStatus? status,
    int? step,
    List<TripMessage>? messages,
    bool? paused,
    double? distanceLeftM,
    double? timeLeftS,
    double? totalM,
    String? street,
    String? from,
    double? lat,
    double? lon,
    Set<int>? skipped,
  }) => TripState(
    status: status ?? this.status,
    from: from ?? this.from,
    to: to,
    step: step ?? this.step,
    messages: messages ?? this.messages,
    paused: paused ?? this.paused,
    live: live,
    tripId: tripId,
    distanceLeftM: distanceLeftM ?? this.distanceLeftM,
    timeLeftS: timeLeftS ?? this.timeLeftS,
    totalM: totalM ?? this.totalM,
    street: street ?? this.street,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    mode: mode,
    simulated: simulated,
    tourId: tourId,
    skipped: skipped ?? this.skipped,
  );
}

AlertKind kindFor(String type, String priority) {
  if (type == 'arrived') return AlertKind.arrived;
  if (type.startsWith('tour_story')) return AlertKind.normal;
  if (type == 'next') return AlertKind.next;
  if (type.contains('close') || type.contains('approach')) {
    return AlertKind.close;
  }
  if (type.contains('off') || type.contains('stale') || type.contains('lost')) {
    return AlertKind.problem;
  }
  return priority == 'high' ? AlertKind.close : AlertKind.normal;
}

class TripController extends Notifier<TripState> {
  Timer? _timer, _poll;
  StreamSubscription<Position>? _gps;
  int _lastMessageId = 0;
  @override
  TripState build() {
    ref.onDispose(_cancel);
    return const TripState();
  }

  void _cancel() {
    _timer?.cancel();
    _poll?.cancel();
    _gps?.cancel();
    _timer = _poll = null;
    _gps = null;
  }

  /// Simulated journey — no network or location needed.
  void start(String from, String to) {
    _cancel();
    state = TripState(status: TripStatus.active, from: from, to: to);
    _publish(
      'Your trip has started. We’ll let you know what’s coming up.',
      AlertKind.normal,
    );
    _timer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!state.paused) advance();
    });
  }

  /// Real journey: POST /v1/trips, then stream GPS to /locations and poll /messages.
  Future<void> startLive({
    required ApiPlace? destination,
    required String query,
    required Position start,
    String? mode,
    String? tourId,
  }) async {
    _cancel();
    unawaited(NotificationService.instance.requestPermission());
    final api = ref.read(apiProvider);
    final trip = await api.createTrip(
      destination: destination,
      query: query,
      startLat: start.latitude,
      startLon: start.longitude,
      mode: mode ?? ref.read(settingsProvider).mode,
      tourId: tourId,
    );
    _lastMessageId = 0;
    state = TripState(
      status: TripStatus.active,
      live: true,
      tripId: trip.id,
      from: trip.startName ?? 'Your location',
      to: trip.destName.isEmpty ? query : trip.destName,
      distanceLeftM: trip.distanceLeftM ?? trip.distanceM,
      timeLeftS: trip.timeLeftS ?? trip.durationS,
      totalM: trip.distanceM,
      street: trip.currentStreet,
      lat: start.latitude,
      lon: start.longitude,
      mode: trip.mode,
      tourId: trip.tourId,
    );
    await _pull(); // the "route ready" / "tour started" message
    _updateCard();
    await _send(start);
    _gps = LocationService().positions().listen((p) {
      state = state.copyWith(lat: p.latitude, lon: p.longitude);
      if (!state.paused) unawaited(_send(p));
    }, onError: (_) {});
    _poll = Timer.periodic(const Duration(seconds: 20), (_) => _pull());
  }

  /// Demo: the server walks a ready-made tour on a virtual clock; we just
  /// listen. No GPS needed, so judges can hear the city described from a chair.
  Future<void> startSimulatedTour(Tour tour) async {
    _cancel();
    unawaited(NotificationService.instance.requestPermission());
    final trip = await ref.read(apiProvider).simulateTour(tour.id);
    _lastMessageId = 0;
    state = TripState(
      status: TripStatus.active,
      live: true,
      simulated: true,
      tripId: trip.id,
      from: tour.stops.first.name,
      to: tour.title,
      distanceLeftM: trip.distanceLeftM ?? trip.distanceM,
      timeLeftS: trip.timeLeftS ?? trip.durationS,
      totalM: trip.distanceM,
      mode: 'tour',
      tourId: tour.id,
    );
    await _pull();
    _updateCard();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _pull());
  }

  Future<void> _send(Position p) async {
    final id = state.tripId;
    if (id == null || state.status != TripStatus.active) return;
    try {
      final (trip, msgs) = await ref.read(apiProvider).sendLocations(id, [
        {
          'lat': p.latitude,
          'lon': p.longitude,
          'accuracy_m': p.accuracy,
          'recorded_at': p.timestamp.toUtc().toIso8601String(),
        },
      ]);
      _apply(trip, msgs, p.latitude, p.longitude);
    } catch (_) {}
  }

  Future<void> _pull() async {
    final id = state.tripId;
    if (id == null || state.status != TripStatus.active) return;
    try {
      final msgs = await ref
          .read(apiProvider)
          .messages(id, since: _lastMessageId);
      final trip = await ref.read(apiProvider).trip(id);
      _apply(trip, msgs, null, null);
    } catch (_) {}
  }

  void _apply(ApiTrip trip, List<ApiMessage> msgs, double? lat, double? lon) {
    final fresh = msgs.where((m) => m.id > _lastMessageId).toList();
    if (fresh.isNotEmpty) _lastMessageId = fresh.last.id;
    state = state.copyWith(
      distanceLeftM: trip.distanceLeftM,
      timeLeftS: trip.timeLeftS,
      totalM: trip.distanceM,
      street: trip.currentStreet,
      from: trip.startName,
      lat: lat,
      lon: lon,
    );
    for (final m in fresh) {
      final kind = kindFor(m.type, m.priority);
      _publish(m.text, kind, type: m.type, params: m.params);
      unawaited(
        NotificationService.instance.alert(
          m.text,
          kind,
          title: m.type.startsWith('tour_story')
              ? '🏛 ${m.params['place'] ?? 'Menged'}'
              : null,
        ),
      );
    }
    _updateCard();
    if (trip.status == 'arrived' || trip.status == 'ended') {
      _arrive();
    }
  }

  void _updateCard() {
    if (!state.live || state.status != TripStatus.active) return;
    unawaited(
      NotificationService.instance.showTripCard(
        destination: state.to,
        distanceLeftM: state.distanceLeftM,
        timeLeftS: state.timeLeftS,
        street: state.street,
        latest: state.messages.isEmpty ? null : state.messages.first.text,
      ),
    );
  }

  void _arrive() {
    if (state.status == TripStatus.arrived) return;
    _cancel();
    unawaited(NotificationService.instance.clearTripCard());
    state = state.copyWith(status: TripStatus.arrived);
    ref
        .read(recentTripsProvider.notifier)
        .add(RecentTrip(state.from, state.to, DateTime.now()));
  }

  void _publish(
    String text,
    AlertKind kind, {
    int? step,
    TripStatus? status,
    String type = 'update',
    Map<String, dynamic> params = const {},
  }) {
    state = state.copyWith(
      status: status,
      step: step,
      messages: [
        TripMessage(text, DateTime.now(), kind, type: type, params: params),
        ...state.messages,
      ],
    );
    final settings = ref.read(settingsProvider);
    if (type.startsWith('tour_story') ||
        settings.alertLevel == 'Chatty' ||
        (settings.alertLevel == 'Normal' && (state.step >= 2 || state.live)) ||
        kind != AlertKind.normal ||
        state.messages.length == 1) {
      unawaited(ref.read(speechProvider).speak(text, settings));
      if (settings.vibration) unawaited(HapticsService().play(kind));
    }
  }

  void advance() {
    if (state.status != TripStatus.active) return;
    if (state.live) {
      unawaited(_pull());
      return;
    }
    final step = state.step + 1;
    final text = switch (step) {
      1 => 'You’re on your way. Continue along the main road.',
      2 => 'You are passing a busy junction. Your destination is still ahead.',
      3 => 'You’re getting closer to ${state.to}. About 8 minutes left.',
      4 => 'Get ready. ${state.to} is about 3 minutes away.',
      5 => 'Your destination is next. Get ready to stop.',
      _ => 'You have arrived at ${state.to}.',
    };
    final kind = switch (step) {
      4 => AlertKind.close,
      5 => AlertKind.next,
      6 => AlertKind.arrived,
      _ => AlertKind.normal,
    };
    _publish(
      text,
      kind,
      step: step,
      status: step == 6 ? TripStatus.arrived : null,
    );
    if (step == 6) {
      _timer?.cancel();
      ref
          .read(recentTripsProvider.notifier)
          .add(RecentTrip(state.from, state.to, DateTime.now()));
    }
  }

  /// "Tell me more": the long story, read aloud.
  Future<PlaceStory?> tellMore(TripMessage m) async {
    final id = state.tripId, pid = m.placeId;
    if (id == null || pid == null) return null;
    final story = await ref.read(apiProvider).story(id, pid);
    unawaited(
      ref
          .read(speechProvider)
          .speak(story.long, ref.read(settingsProvider), force: true),
    );
    return story;
  }

  /// "Skip": stop talking and collapse this story.
  void skip(TripMessage m) {
    unawaited(ref.read(speechProvider).stop());
    final pid = m.placeId;
    if (pid != null) state = state.copyWith(skipped: {...state.skipped, pid});
  }

  void pause() => state = state.copyWith(paused: !state.paused);

  /// GET /v1/where in live mode; a demo description otherwise.
  Future<String> whereAmI() async {
    if (state.live) {
      try {
        double? lat = state.lat, lon = state.lon;
        try {
          final p = await LocationService().accurate(
            target: 60,
            wait: const Duration(seconds: 6),
          );
          lat = p.latitude;
          lon = p.longitude;
        } catch (_) {}
        if (lat == null || lon == null) throw Exception('no position');
        return await ref.read(apiProvider).where(lat, lon);
      } catch (_) {
        if (state.street != null) return 'You are on ${state.street}.';
      }
    }
    return state.step == 0
        ? 'Starting at ${state.from}. This is a demo location.'
        : 'On the simulated route from ${state.from} to ${state.to}. This is a demo location.';
  }

  Future<bool> repeat() => ref
      .read(speechProvider)
      .speak(state.latest, ref.read(settingsProvider), force: true);
  void stop() {
    final id = state.live && state.status == TripStatus.active
        ? state.tripId
        : null;
    _cancel();
    unawaited(NotificationService.instance.clearTripCard());
    if (id != null) {
      unawaited(
        ref.read(apiProvider).endTrip(id).then((_) {}, onError: (_) {}),
      );
    }
    unawaited(ref.read(speechProvider).stop());
    state = const TripState();
  }
}

class RecentTrip {
  const RecentTrip(this.from, this.to, this.date);
  final String from, to;
  final DateTime date;
}

class RecentTripsController extends Notifier<List<RecentTrip>> {
  @override
  List<RecentTrip> build() {
    try {
      final raw = ref.read(preferencesProvider).getString('menged.recent');
      if (raw == null) return [];
      return (jsonDecode(raw) as List)
          .map(
            (e) => RecentTrip(
              e['from'] as String,
              e['to'] as String,
              DateTime.parse(e['date'] as String),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  void add(RecentTrip trip) {
    state = [trip, ...state].take(5).toList();
    unawaited(
      ref
          .read(preferencesProvider)
          .setString(
            'menged.recent',
            jsonEncode(
              state
                  .map(
                    (e) => {
                      'from': e.from,
                      'to': e.to,
                      'date': e.date.toIso8601String(),
                    },
                  )
                  .toList(),
            ),
          ),
    );
  }
}
