import 'package:fidelidapp/presentation/viewmodels/animation/animation_trigger_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:lottie/lottie.dart';

class AnimationOverlay extends ConsumerStatefulWidget {
  const AnimationOverlay({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AnimationOverlay> createState() => _AnimationOverlayState();
}

class _AnimationOverlayState extends ConsumerState<AnimationOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;
  bool _isExiting = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.0,
          end: 1.2,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.2,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
    ]).animate(_controller);

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _triggerExit() {
    if (_isExiting) return;
    _isExiting = true;
    _controller.reverse().then((_) {
      if (mounted) {
        ref.read(animationTriggerProvider.notifier).stop();
        _isExiting = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(animationTriggerProvider);

    ref.listen(animationTriggerProvider, (prev, next) {
      if (next.isPlaying && !(prev?.isPlaying ?? false)) {
        _isExiting = false;
        _controller.forward(from: 0.0);
      }
    });

    return Stack(
      children: [
        widget.child,
        if (state.isPlaying)
          Positioned.fill(
            child: Material(
              color: Colors.black.withOpacity(0.5),
              child: InkWell(
                onTap: _triggerExit,
                child: Center(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          0,
                          _slideAnimation.value.dy *
                              200 *
                              (1 - _controller.value),
                        ),
                        child: Transform.scale(
                          scale: _scaleAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Glow/Aura backdrop effect
                        Container(
                          width: 300,
                          height: 300,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withOpacity(0.3),
                                blurRadius: 100,
                                spreadRadius: 50,
                              ),
                              BoxShadow(
                                color: Theme.of(
                                  context,
                                ).colorScheme.tertiary.withOpacity(0.3),
                                blurRadius: 120,
                                spreadRadius: 20,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 450,
                              height: 450,
                              child: state.url?.startsWith('http') == true
                                  ? Lottie.network(
                                      state.url!,
                                      repeat: false,
                                      onLoaded: (composition) {
                                        Future.delayed(
                                          composition.duration -
                                              const Duration(milliseconds: 300),
                                          () {
                                            if (context.mounted) _triggerExit();
                                          },
                                        );
                                      },
                                    )
                                  : Lottie.asset(
                                      state.url ??
                                          'assets/animations/success_check.json',
                                      repeat: false,
                                      onLoaded: (composition) {
                                        Future.delayed(
                                          composition.duration -
                                              const Duration(milliseconds: 300),
                                          () {
                                            if (context.mounted) _triggerExit();
                                          },
                                        );
                                      },
                                    ),
                            ),
                            const Gap(8),
                            if (state.label != null)
                              Text(
                                state.label!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 15,
                                      offset: Offset(0, 6),
                                    ),
                                    Shadow(
                                      color: Colors.black87,
                                      blurRadius: 30,
                                      offset: Offset(0, 10),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
