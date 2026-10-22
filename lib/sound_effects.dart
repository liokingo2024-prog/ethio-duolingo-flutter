import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// The app's short interface sounds. Amharic words are played by
/// [SpeechService]; these are feedback effects only.
enum GameSound { tap, correct, wrong, complete, step, listenStart, listenStop }

/// Plays interface sounds.
///
/// The UI talks to this interface so widget tests can record effects without
/// the audio plugins.
abstract class SoundEffects {
  /// Whether effects are audible. The mute toggle in the UI flips this.
  ValueNotifier<bool> get enabled;

  /// Loads the effects ahead of the first interaction. Safe to call twice.
  Future<void> preload();

  Future<void> play(GameSound sound);

  void dispose();
}

/// The sound layer the UI uses. Tests replace it with a recorder.
SoundEffects soundEffects = DeviceSoundEffects();

/// One preloaded player per effect: short files, no decoding stalls, and quick
/// repeat taps do not cut each other off.
class DeviceSoundEffects implements SoundEffects {
  static const Map<GameSound, String> _assets = <GameSound, String>{
    GameSound.tap: 'assets/sfx/tap.wav',
    GameSound.correct: 'assets/sfx/correct.wav',
    GameSound.wrong: 'assets/sfx/wrong.wav',
    GameSound.complete: 'assets/sfx/complete.wav',
    GameSound.step: 'assets/sfx/step.wav',
    GameSound.listenStart: 'assets/sfx/listen-start.wav',
    GameSound.listenStop: 'assets/sfx/listen-stop.wav',
  };

  final Map<GameSound, AudioPlayer> _players = <GameSound, AudioPlayer>{};
  final Map<GameSound, Future<AudioPlayer?>> _loading =
      <GameSound, Future<AudioPlayer?>>{};
  bool _disposed = false;

  @override
  final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  @override
  Future<void> preload() async {
    for (final GameSound sound in GameSound.values) {
      await _ensure(sound);
    }
  }

  Future<AudioPlayer?> _ensure(GameSound sound) {
    return _loading[sound] ??= _load(sound);
  }

  Future<AudioPlayer?> _load(GameSound sound) async {
    if (_disposed) return null;
    final AudioPlayer player = AudioPlayer();
    _players[sound] = player;
    try {
      await player.setAsset(_assets[sound]!);
      return player;
    } catch (_) {
      // No audio engine (or a missing asset): stay silent rather than crash,
      // and allow a later attempt to retry.
      _players.remove(sound);
      _loading.remove(sound);
      unawaited(player.dispose());
      return null;
    }
  }

  @override
  Future<void> play(GameSound sound) async {
    if (_disposed || !enabled.value) return;
    final AudioPlayer? player = await _ensure(sound);
    if (player == null || _disposed) return;
    try {
      await player.seek(Duration.zero);
      unawaited(player.play().catchError((Object _) {}));
    } catch (_) {
      // A failed effect must never interrupt a lesson.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final AudioPlayer player in _players.values) {
      player.dispose();
    }
    _players.clear();
    enabled.dispose();
  }
}
