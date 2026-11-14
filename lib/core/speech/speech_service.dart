import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';
import '../settings/settings.dart';

/// One queue for all guidance, so updates never speak over each other.
class SpeechService {
  final FlutterTts _tts = FlutterTts();
  Future<void> _queue = Future.value();
  int _generation = 0;
  Future<bool> speak(String text, AppSettings settings, {bool force = false}) {
    if ((!settings.voice && !force) || settings.screenReader) {
      return Future.value(false);
    }
    final generation = _generation;
    var success = false;
    _queue = _queue.catchError((Object _) {}).then((_) async {
      if (generation != _generation) return;
      try {
        await _tts.awaitSpeakCompletion(true);
        final language = switch (settings.language) {
          'Amharic' => 'am-ET',
          'Afaan Oromo' => 'om-ET',
          _ => 'en-US',
        };
        if (await _tts.isLanguageAvailable(language) != true) return;
        await _tts.setLanguage(language);
        await _tts.setSpeechRate(kIsWeb ? settings.speed * 2 : settings.speed);
        await _tts
            .speak(text)
            .timeout(
              const Duration(seconds: 25),
              onTimeout: () async {
                await _tts.stop();
                throw StateError('Speech timed out');
              },
            );
        success = true;
      } catch (_) {
        /* Text guidance remains available without a speech engine. */
      }
    });
    return _queue.then((_) => success);
  }

  Future<void> stop() async {
    _generation++;
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
