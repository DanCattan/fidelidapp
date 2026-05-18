import 'dart:ui';
import 'package:fidelidapp/domain/entities/client_tier.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

void showRankUpOverlay(BuildContext context, ClientTier newTier, VoidCallback onComplete) {
  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black87,
    transitionDuration: const Duration(milliseconds: 500),
    pageBuilder: (context, anim1, anim2) {
      return _RankUpAnimationWidget(tier: newTier, onComplete: onComplete);
    },
    transitionBuilder: (context, anim1, anim2, child) {
      return FadeTransition(
        opacity: anim1,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15 * anim1.value, sigmaY: 15 * anim1.value),
          child: child,
        ),
      );
    },
  );
}

class _RankUpAnimationWidget extends StatefulWidget {
  const _RankUpAnimationWidget({required this.tier, required this.onComplete});

  final ClientTier tier;
  final VoidCallback onComplete;

  @override
  State<_RankUpAnimationWidget> createState() => _RankUpAnimationWidgetState();
}

class _RankUpAnimationWidgetState extends State<_RankUpAnimationWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.2).chain(CurveTween(curve: Curves.easeOutBack)), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 20),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 40),
    ]).animate(_controller);

    _glowAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: Curves.easeOut)), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.8).chain(CurveTween(curve: Curves.easeInOut)), weight: 40),
    ]).animate(_controller);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getTierColor() {
    switch (widget.tier) {
      case ClientTier.bronze: return const Color(0xFFCD7F32);
      case ClientTier.silver: return const Color(0xFFC0C0C0);
      case ClientTier.gold: return const Color(0xFFFFD700);
      case ClientTier.platinum: return const Color(0xFFE5E4E2);
      case ClientTier.diamond: return const Color(0xFFB9F2FF);
      case ClientTier.legend: return const Color(0xFFFF4500);
    }
  }

  String _getTierName() {
    switch (widget.tier) {
      case ClientTier.bronze: return 'BRONCE';
      case ClientTier.silver: return 'PLATA';
      case ClientTier.gold: return 'ORO';
      case ClientTier.platinum: return 'PLATINO';
      case ClientTier.diamond: return 'DIAMANTE';
      case ClientTier.legend: return 'LEYENDA';
    }
  }

  @override
  Widget build(BuildContext context) {
    final tierColor = _getTierColor();

    return Material(
      color: Colors.transparent,
      child: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.all(40),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tierColor.withAlpha(40),
                      boxShadow: [
                        BoxShadow(
                          color: tierColor.withAlpha((100 * _glowAnimation.value).toInt()),
                          blurRadius: 100 * _glowAnimation.value,
                          spreadRadius: 20 * _glowAnimation.value,
                        )
                      ],
                      border: Border.all(
                        color: tierColor.withAlpha((255 * _glowAnimation.value).toInt().clamp(0, 255)),
                        width: 4,
                      ),
                    ),
                    child: Icon(
                      Icons.workspace_premium_rounded,
                      size: 100,
                      color: tierColor,
                    ),
                  ),
                ),
                const Gap(40),
                Opacity(
                  opacity: _glowAnimation.value,
                  child: Column(
                    children: [
                      const Text(
                        '¡RANK UP!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                          shadows: [
                            Shadow(color: Colors.white54, blurRadius: 20)
                          ]
                        ),
                      ),
                      const Gap(8),
                      Text(
                        'HAS ALCANZADO EL RANGO ${_getTierName()}',
                        style: TextStyle(
                          color: tierColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const Gap(60),
                      FilledButton(
                        onPressed: () {
                          Navigator.pop(context);
                          widget.onComplete();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: tierColor,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        ),
                        child: const Text(
                          'CONTINUAR',
                          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5),
                        ),
                      )
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
