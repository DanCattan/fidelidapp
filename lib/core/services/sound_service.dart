// lib/core/services/sound_service.dart
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides a global instance of [SoundService].
final soundServiceProvider = Provider<SoundService>((ref) {
  return SoundService();
});

/// Service responsible for playing short UI sound effects.
class SoundService {
  SoundService() : _player = AudioPlayer() {
    // Pre-load common sounds (optional) for lower latency
    _player.setSource(AssetSource('sounds/coin.mp3'));
  }

  final AudioPlayer _player;

  /// Plays a success/chime sound.
  Future<void> playSuccess() async {
    try {
      await _player.play(AssetSource('sounds/success.mp3'), volume: 0.5);
    } on Exception catch (_) {
      // Ignore audio errors in production so UI doesn't crash
    }
  }

  /// Plays a coin/redeem sound.
  Future<void> playCoin() async {
    try {
      await _player.play(AssetSource('sounds/coin.mp3'), volume: 0.6);
    } on Exception catch (_) {
      // Ignore
    }
  }
}
