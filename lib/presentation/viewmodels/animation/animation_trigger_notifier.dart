// lib/presentation/viewmodels/animation/animation_trigger_notifier.dart
import 'package:audioplayers/audioplayers.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'animation_trigger_notifier.freezed.dart';
part 'animation_trigger_notifier.g.dart';

final _audioPlayer = AudioPlayer();

@freezed
abstract class AnimationState with _$AnimationState {
  const factory AnimationState({
    String? url,
    String? label,
    @Default(false) bool isPlaying,
    @Default(false) bool isConfetti,
  }) = _AnimationState;
}

@riverpod
class AnimationTrigger extends _$AnimationTrigger {
  @override
  AnimationState build() {
    return const AnimationState(url: null, label: null);
  }

  void triggerStamp() {
    _audioPlayer.play(AssetSource('sounds/coin.mp3'));
    state = const AnimationState(
      url: 'assets/animations/stamp.json',
      label: '¡Sello obtenido!',
      isPlaying: true,
      isConfetti: false,
    );
  }

  void triggerReward() {
    _audioPlayer.play(AssetSource('sounds/success.mp3'));
    state = const AnimationState(
      url: 'assets/animations/reward.json',
      label: '¡Recompensa Canjeada!',
      isPlaying: true,
      isConfetti: true,
    );
  }

  void triggerLevelUp(String tierName) {
    _audioPlayer.play(AssetSource('sounds/success.mp3'));
    state = AnimationState(
      url:
          'assets/animations/reward.json', // Fallback to confetti due to 403 on trophy
      label: '¡Subiste de Nivel: $tierName!',
      isPlaying: true,
      isConfetti: true,
    );
  }

  void triggerAchievement(String title) {
    _audioPlayer.play(AssetSource('sounds/success.mp3')); // Using success sound
    state = AnimationState(
      url: 'assets/animations/reward.json', // Fallback to confetti
      label: 'Logro Desbloqueado: $title',
      isPlaying: true,
      isConfetti: true,
    );
  }

  void stop() {
    state = state.copyWith(isPlaying: false);
  }
}
