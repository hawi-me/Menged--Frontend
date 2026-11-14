import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/settings/settings.dart';
import '../../core/haptics/haptics_service.dart';
import '../../core/speech/speech_service.dart';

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
  const TripMessage(this.text, this.time, this.kind);
  final String text;
  final DateTime time;
  final AlertKind kind;
}

class TripState {
  const TripState({
    this.status = TripStatus.idle,
    this.from = '',
    this.to = '',
    this.step = 0,
    this.messages = const [],
    this.paused = false,
  });
  final TripStatus status;
  final String from, to;
  final int step;
  final List<TripMessage> messages;
  final bool paused;
  int get minutes => [25, 20, 14, 8, 3, 1, 0][step];
  String get distance => ['5.2', '4.3', '3.1', '1.8', '0.6', '0.2', '0'][step];
  String get latest =>
      messages.isEmpty ? 'Ready when you are.' : messages.first.text;
}

class TripController extends Notifier<TripState> {
  Timer? _timer;
  @override
  TripState build() {
    ref.onDispose(() => _timer?.cancel());
    return const TripState();
  }

  void start(String from, String to) {
    _timer?.cancel();
    state = TripState(status: TripStatus.active, from: from, to: to);
    _publish(
      'Your trip has started. We’ll let you know what’s coming up.',
      AlertKind.normal,
    );
    _timer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!state.paused) advance();
    });
  }

  void _publish(String text, AlertKind kind, {int? step, TripStatus? status}) {
    state = TripState(
      status: status ?? state.status,
      from: state.from,
      to: state.to,
      step: step ?? state.step,
      paused: state.paused,
      messages: [TripMessage(text, DateTime.now(), kind), ...state.messages],
    );
    final settings = ref.read(settingsProvider);
    if (settings.alertLevel == 'Chatty' ||
        (settings.alertLevel == 'Normal' && state.step >= 2) ||
        kind != AlertKind.normal ||
        state.step == 0) {
      unawaited(ref.read(speechProvider).speak(text, settings));
      if (settings.vibration) unawaited(HapticsService().play(kind));
    }
  }

  void advance() {
    if (state.status != TripStatus.active) return;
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

  void pause() {
    state = TripState(
      status: state.status,
      from: state.from,
      to: state.to,
      step: state.step,
      messages: state.messages,
      paused: !state.paused,
    );
  }

  Future<bool> repeat() => ref
      .read(speechProvider)
      .speak(state.latest, ref.read(settingsProvider), force: true);
  void stop() {
    _timer?.cancel();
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
