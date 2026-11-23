import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../haptics/haptics_service.dart';

/// Lock-screen notifications for live trips:
///  * an ongoing "trip card" (like the bot's pinned message), kept up to date;
///  * a heads-up alert for each guidance message while the app is not open.
/// Every call is best effort: a missing plugin (tests, web) never breaks a trip.
class NotificationService with WidgetsBindingObserver {
  NotificationService._();
  static final instance = NotificationService._();

  static const _cardId = 1;
  static const _cardChannel = AndroidNotificationChannel(
    'menged_trip',
    'Trip status',
    description: 'Distance and time left on your live trip.',
    importance: Importance.low,
    playSound: false,
    enableVibration: false,
  );
  static const _alertChannel = AndroidNotificationChannel(
    'menged_guidance',
    'Guidance alerts',
    description: 'Updates as you travel, such as “your stop is next”.',
    importance: Importance.max,
  );

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _foreground = true;
  int _nextId = 100;

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    if (_ready || !_supported) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(_cardChannel);
      await android?.createNotificationChannel(_alertChannel);
      WidgetsBinding.instance.addObserver(this);
      _ready = true;
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _foreground = state == AppLifecycleState.resumed;

  /// Asks for POST_NOTIFICATIONS (Android 13+). Returns whether it was granted.
  Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;
    try {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// The ongoing trip card: "To X · 4.7 km left · about 8 min · 📍 street".
  Future<void> showTripCard({
    required String destination,
    double? distanceLeftM,
    double? timeLeftS,
    String? street,
    String? latest,
  }) async {
    if (!_ready) return;
    final parts = [
      if (distanceLeftM != null)
        '${(distanceLeftM / 1000).toStringAsFixed(1)} km left',
      if (timeLeftS != null) 'about ${(timeLeftS / 60).ceil()} min',
    ];
    final summary = parts.isEmpty
        ? 'Following your location'
        : parts.join(' · ');
    final body = [
      summary,
      if (street != null && street.isNotEmpty) '📍 $street',
      if (latest != null && latest.isNotEmpty) latest,
    ].join('\n');
    try {
      await _plugin.show(
        id: _cardId,
        title: '🧭 To $destination',
        body: summary,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _cardChannel.id,
            _cardChannel.name,
            channelDescription: _cardChannel.description,
            importance: Importance.low,
            priority: Priority.low,
            ongoing: true,
            autoCancel: false,
            onlyAlertOnce: true,
            showWhen: false,
            category: AndroidNotificationCategory.navigation,
            visibility: NotificationVisibility.public,
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
      );
    } catch (_) {}
  }

  /// A heads-up alert for one guidance message. Skipped while the app is open,
  /// because the screen (and voice) already show it.
  Future<void> alert(
    String text,
    AlertKind kind, {
    bool always = false,
    String? title,
  }) async {
    if (!_ready || (_foreground && !always)) return;
    final heading =
        title ??
        switch (kind) {
          AlertKind.arrived => '✅ You have arrived',
          AlertKind.next => '🔔 Your stop is next',
          AlertKind.close => '📍 Getting close',
          AlertKind.problem => '⚠️ Heads up',
          AlertKind.normal => 'Menged',
        };
    try {
      await _plugin.show(
        id: _nextId++,
        title: heading,
        body: text,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _alertChannel.id,
            _alertChannel.name,
            channelDescription: _alertChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.navigation,
            visibility: NotificationVisibility.public,
            vibrationPattern: Int64List.fromList(
              HapticsService.patterns[kind]!,
            ),
            styleInformation: BigTextStyleInformation(text),
            ticker: text,
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> clearTripCard() async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _cardId);
    } catch (_) {}
  }
}
