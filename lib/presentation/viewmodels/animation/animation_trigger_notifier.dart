// lib/presentation/viewmodels/animation/animation_trigger_notifier.dart
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'animation_trigger_notifier.freezed.dart';
part 'animation_trigger_notifier.g.dart';

final _audioPlayer = AudioPlayer();

@freezed
abstract class AnimationState with _$AnimationState {
  const factory AnimationState({
    String? title,
    String? subtitle,
    IconData? icon,
    @Default(false) bool isPlaying,
    @Default(false) bool isConfetti,
    @Default(false) bool isError,
  }) = _AnimationState;
}

@riverpod
class AnimationTrigger extends _$AnimationTrigger {
  @override
  AnimationState build() {
    return const AnimationState();
  }

  void triggerStamp() {
    _audioPlayer.play(AssetSource('sounds/coin.mp3')).catchError((_) {});
    state = const AnimationState(
      title: '¡Sello obtenido!',
      subtitle: 'Tu recompensa está un paso más cerca.',
      icon: Icons.star_rounded,
      isPlaying: true,
      isConfetti: false,
    );
  }

  void triggerReward() {
    _audioPlayer.play(AssetSource('sounds/success.mp3')).catchError((_) {});
    state = const AnimationState(
      title: '¡Recompensa Canjeada!',
      subtitle: 'Disfruta de tu beneficio premium.',
      icon: Icons.redeem_rounded,
      isPlaying: true,
      isConfetti: true,
    );
  }

  void triggerLevelUp(String tierName) {
    _audioPlayer.play(AssetSource('sounds/success.mp3')).catchError((_) {});
    state = AnimationState(
      title: '¡Sube de Nivel!',
      subtitle: tierName,
      icon: Icons.military_tech_rounded,
      isPlaying: true,
      isConfetti: true,
    );
  }

  void triggerAchievement(String title) {
    _audioPlayer.play(AssetSource('sounds/success.mp3')).catchError((_) {});
    state = AnimationState(
      title: '¡Logro Desbloqueado!',
      subtitle: title,
      icon: Icons.emoji_events_rounded,
      isPlaying: true,
      isConfetti: true,
    );
  }

  void triggerError(String title, [String? subtitle]) {
    _audioPlayer.play(AssetSource('sounds/error.mp3')).catchError((_) {});
    state = AnimationState(
      title: title,
      subtitle: subtitle,
      icon: Icons.error_outline_rounded,
      isPlaying: true,
      isConfetti: false,
      isError: true,
    );
  }

  void triggerSuccess(String title, [String? subtitle]) {
    _audioPlayer.play(AssetSource('sounds/success.mp3')).catchError((_) {});
    state = AnimationState(
      title: title,
      subtitle: subtitle,
      icon: Icons.check_circle_outline_rounded,
      isPlaying: true,
      isConfetti: true,
      isError: false,
    );
  }

  void stop() {
    state = state.copyWith(isPlaying: false);
  }
}
