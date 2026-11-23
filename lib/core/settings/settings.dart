import 'dart:async';
import 'dart:convert';
import '../api/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(),
);
final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class AppSettings {
  const AppSettings({
    this.voice = true,
    this.vibration = true,
    this.screenReader = false,
    this.speed = 0.5,
    this.alertLevel = 'Normal',
    this.language = 'English',
    this.theme = ThemeMode.system,
    this.onboarded = false,
    this.home = '',
    this.work = '',
    this.mode = 'commute',
  });
  final bool voice, vibration, screenReader, onboarded;
  final double speed;
  final String alertLevel, language, home, work;

  /// 'commute' (short updates) or 'tour' (stories about places passed).
  final String mode;
  bool get tour => mode == 'tour';
  final ThemeMode theme;
  AppSettings copyWith({
    bool? voice,
    bool? vibration,
    bool? screenReader,
    bool? onboarded,
    double? speed,
    String? alertLevel,
    String? language,
    ThemeMode? theme,
    String? home,
    String? work,
    String? mode,
  }) => AppSettings(
    voice: voice ?? this.voice,
    vibration: vibration ?? this.vibration,
    screenReader: screenReader ?? this.screenReader,
    onboarded: onboarded ?? this.onboarded,
    speed: speed ?? this.speed,
    alertLevel: alertLevel ?? this.alertLevel,
    language: language ?? this.language,
    theme: theme ?? this.theme,
    home: home ?? this.home,
    work: work ?? this.work,
    mode: mode ?? this.mode,
  );
  Map<String, dynamic> toJson() => {
    'voice': voice,
    'vibration': vibration,
    'screenReader': screenReader,
    'speed': speed,
    'alertLevel': alertLevel,
    'language': language,
    'theme': theme.name,
    'onboarded': onboarded,
    'home': home,
    'work': work,
    'mode': mode,
  };
  factory AppSettings.fromJson(Map<String, dynamic> data) => AppSettings(
    voice: data['voice'] as bool? ?? true,
    vibration: data['vibration'] as bool? ?? true,
    screenReader: data['screenReader'] as bool? ?? false,
    speed: (data['speed'] as num?)?.toDouble() ?? .5,
    alertLevel: data['alertLevel'] as String? ?? 'Normal',
    language: data['language'] as String? ?? 'English',
    theme: ThemeMode.values.firstWhere(
      (t) => t.name == data['theme'],
      orElse: () => ThemeMode.system,
    ),
    onboarded: data['onboarded'] as bool? ?? false,
    home: data['home'] as String? ?? '',
    work: data['work'] as String? ?? '',
    mode: data['mode'] == 'tour' ? 'tour' : 'commute',
  );
}

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    try {
      final raw = ref.read(preferencesProvider).getString('menged.settings');
      return raw == null
          ? const AppSettings()
          : AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings value) async {
    await ref
        .read(preferencesProvider)
        .setString('menged.settings', jsonEncode(value.toJson()));
    final old = state;
    state = value;
    if (old.language != value.language ||
        old.voice != value.voice ||
        old.alertLevel != value.alertLevel ||
        old.mode != value.mode) {
      // Best effort: keep the server's voice/alert rules in step with the app.
      unawaited(
        ref.read(apiProvider).putSettings(value).then((_) {}, onError: (_) {}),
      );
    }
  }
}
