import 'package:fidelidapp/presentation/viewmodels/animation/animation_trigger_notifier.dart';
import 'package:fidelidapp/presentation/widgets/animations/elegant_confetti.dart';
import 'package:fidelidapp/presentation/widgets/animations/glass_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AnimationOverlay extends ConsumerStatefulWidget {
  const AnimationOverlay({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AnimationOverlay> createState() => _AnimationOverlayState();
}

class _AnimationOverlayState extends ConsumerState<AnimationOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _toastController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _toastController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.5),
      end: const Offset(0, 0.1),
    ).animate(CurvedAnimation(parent: _toastController, curve: Curves.easeOutExpo));
  }

  @override
  void dispose() {
    _toastController.dispose();
    super.dispose();
  }

  void _hideToast() {
    _toastController.reverse().then((_) {
      if (mounted) {
        ref.read(animationTriggerProvider.notifier).stop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(animationTriggerProvider);

    ref.listen(animationTriggerProvider, (prev, next) {
      if (next.isPlaying && !(prev?.isPlaying ?? false)) {
        HapticFeedback.heavyImpact();
        _toastController.forward(from: 0.0);
        
        Future.delayed(const Duration(milliseconds: 3500), () {
          if (mounted && ref.read(animationTriggerProvider).isPlaying) {
            _hideToast();
          }
        });
      }
    });

    return Stack(
      children: [
        widget.child,

        if (state.isPlaying && state.isConfetti)
          const Positioned.fill(
             child: IgnorePointer(child: ElegantConfetti()),
          ),

        if (state.isPlaying && state.title != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: true, // Non-blocking
              child: SlideTransition(
                position: _slideAnimation,
                child: GlassToast(
                  title: state.title!,
                  subtitle: state.subtitle,
                  icon: state.icon,
                  isError: state.isError,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
