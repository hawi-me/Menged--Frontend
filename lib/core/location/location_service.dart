import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Asks for location permission only (no GPS fix). True if granted.
  Future<bool> requestPermission() async {
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    return p == LocationPermission.always || p == LocationPermission.whileInUse;
  }

  Future<Position> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Turn on location services and try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location is unavailable. You can type your starting place instead.',
      );
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  /// A fresh fix good enough for routing. Waits up to [wait] for an accuracy
  /// of [target] metres and returns the best fix seen — never a cached one.
  /// (The server ignores points worse than 100 m, so a coarse fix is useless.)
  Future<Position> accurate({
    double target = 40,
    Duration wait = const Duration(seconds: 20),
  }) async {
    var best = await current();
    if (best.accuracy <= target) return best;
    final done = Completer<void>();
    final sub =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: 0,
          ),
        ).listen((p) {
          if (p.accuracy < best.accuracy) best = p;
          if (best.accuracy <= target && !done.isCompleted) done.complete();
        }, onError: (_) {});
    await Future.any([done.future, Future<void>.delayed(wait)]);
    await sub.cancel();
    return best;
  }

  Stream<Position> positions() => Geolocator.getPositionStream(
    locationSettings: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: 10,
            intervalDuration: const Duration(seconds: 5),
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: 'Menged is guiding your trip',
              notificationText:
                  'Location is used only while your trip is active.',
              enableWakeLock: true,
            ),
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 20,
          ),
  );
}
