import 'package:just_audio/just_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'word_audio.dart';

/// Plays a word out loud and listens to the learner say it back.
///
/// The app talks to this interface so widget tests can run without the
/// platform plugins.
abstract class SpeechService {
  /// Plays the bundled Amharic clip for [amharic]. Falls back to the device
  /// voice (Amharic if available, otherwise [phonetic]) and returns false when
  /// the platform cannot play audio at all.
  ///
  /// The future completes when the audio has finished.
  Future<bool> speak({required String amharic, required String phonetic});

  /// Starts a listening session.
  ///
  /// [onWords] may fire several times with partial transcripts. [onLevel] fires
  /// with the microphone loudness between 0 and 1. [onDone] fires once when the
  /// session ends, with or without a transcript. Returns false when the
  /// microphone is unavailable or permission was refused.
  Future<bool> listen({
    required ValueChanged<String> onWords,
    required VoidCallback onDone,
    ValueChanged<double>? onLevel,
  });

  Future<void> stopListening();

  void dispose();
}

/// Real implementation: bundled recordings, with browser speech synthesis and
/// speech recognition on web, and the platform engines on Android.
class DeviceSpeechService implements SpeechService {
  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  bool _ttsConfigured = false;
  bool _hasAmharicVoice = false;
  bool? _canListen;
  bool _finished = false;
  bool _sessionActive = false;
  bool _disposed = false;

  Future<void> _configureTts() async {
    if (_ttsConfigured) return;
    _ttsConfigured = true;
    // Browsers only publish their voice list after it has been requested once.
    if (kIsWeb) {
      try {
        await _tts.getVoices;
      } catch (_) {
        // Not fatal: the phonetic fallback still speaks.
      }
    }
    try {
      _hasAmharicVoice = await _tts.isLanguageAvailable('am-ET') == true;
    } catch (_) {
      _hasAmharicVoice = false;
    }
    try {
      await _tts.setLanguage(_hasAmharicVoice ? 'am-ET' : 'en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1);
      await _tts.setVolume(1);
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {
      // Keep platform defaults rather than failing to speak at all.
    }
  }

  /// Plays the recorded Amharic clip, which needs no installed voice and works
  /// offline. Returns false when the word has no clip or playback failed.
  Future<bool> _playClip(String asset) async {
    try {
      await _player.stop();
      await _player.setAsset('assets/$asset');
      // `play` completes when the clip ends; the timeout guards a stalled engine.
      await _player.play().timeout(
        const Duration(seconds: 12),
        onTimeout: () {},
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> speak({
    required String amharic,
    required String phonetic,
  }) async {
    if (_disposed) return false;

    final clip = wordAudio[amharic];
    if (clip != null && await _playClip(clip)) return true;

    await _configureTts();
    try {
      await _tts.stop();
      await _tts.speak(_hasAmharicVoice ? amharic : phonetic);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> listen({
    required ValueChanged<String> onWords,
    required VoidCallback onDone,
    ValueChanged<double>? onLevel,
  }) async {
    if (_disposed || _canListen == false) return false;

    if (_canListen == null) {
      try {
        _canListen = await _stt.initialize(
          onError: (Object error) => _finish(onDone),
          onStatus: (String status) {
            if (status == SpeechToText.doneStatus ||
                status == SpeechToText.notListeningStatus) {
              _finish(onDone);
            }
          },
        );
      } catch (_) {
        _canListen = false;
      }
      if (_canListen != true) return false;
    }

    _finished = false;
    _sessionActive = false;

    // Use an Amharic recognizer when the device has one; otherwise the default
    // locale still gives us a usable transcript of the attempt.
    var locale = 'en_US';
    try {
      final locales = await _stt.locales();
      final amharic = locales
          .where((locale) => locale.localeId.toLowerCase().startsWith('am'))
          .toList();
      if (amharic.isNotEmpty) locale = amharic.first.localeId;
    } catch (_) {
      // Locale discovery is best effort.
    }

    try {
      // Status callbacks fired while initialising must not end the session.
      _sessionActive = true;
      await _stt.listen(
        onResult: (result) {
          if (result.recognizedWords.trim().isEmpty) return;
          onWords(result.recognizedWords);
        },
        onSoundLevelChange: onLevel == null
            ? null
            : (level) => onLevel(((level + 2) / 12).clamp(0.0, 1.0)),
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(seconds: 8),
          pauseFor: const Duration(seconds: 3),
          partialResults: true,
          cancelOnError: true,
          localeId: locale,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  void _finish(VoidCallback onDone) {
    if (_finished || !_sessionActive) return;
    _finished = true;
    _sessionActive = false;
    onDone();
  }

  @override
  Future<void> stopListening() async {
    try {
      await _stt.stop();
    } catch (_) {
      // Nothing to stop.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _player.dispose();
    _tts.stop();
    _stt.cancel();
  }
}
