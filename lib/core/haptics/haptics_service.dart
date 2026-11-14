import 'package:vibration/vibration.dart';

enum AlertKind { normal, close, next, arrived, problem }

class HapticsService {
  static const patterns = {
    AlertKind.normal: [0, 100],
    AlertKind.close: [0, 100, 120, 100],
    AlertKind.next: [0, 100, 120, 100, 120, 100],
    AlertKind.arrived: [0, 700],
    AlertKind.problem: [0, 450, 150, 100, 150, 450],
  };
  Future<void> play(AlertKind kind) async {
    try {
      if (await Vibration.hasVibrator()) {
        await Vibration.vibrate(pattern: patterns[kind]!);
      }
    } catch (_) {}
  }
}
