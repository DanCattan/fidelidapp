// lib/presentation/widgets/surprise_gift_overlay.dart
// ─────────────────────────────────────────────────────────────────────────────
// Full-screen Lottie overlay shown when a client receives a surprise gift.
// Minimal, friendly, auto-dismisses. Does not grant points.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/surprise_gift.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';

class SurpriseGiftOverlay extends StatefulWidget {
  const SurpriseGiftOverlay({
    super.key,
    required this.giftName,
    required this.commerceName,
    required this.expiresAt,
    this.onDismiss,
  });

  final String giftName;
  final String commerceName;
  final DateTime expiresAt;
  final VoidCallback? onDismiss;

  /// Convenience static method to show the overlay as a global route.
  static Future<void> show(BuildContext context, {required ReceivedGift gift}) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar regalo',
      barrierColor: Colors.black.withAlpha(160),
      transitionDuration: const Duration(milliseconds: 400),
      transitionBuilder: (_, animation, __, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      pageBuilder: (_, __, ___) => SurpriseGiftOverlay(
        giftName: gift.giftName,
        commerceName: gift.commerceName,
        expiresAt: gift.expiresAt,
        onDismiss: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    );
  }

  @override
  State<SurpriseGiftOverlay> createState() => _SurpriseGiftOverlayState();
}

class _SurpriseGiftOverlayState extends State<SurpriseGiftOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    // Auto-dismiss after animation completes (≈3 seconds)
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) widget.onDismiss?.call();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final expiryStr = DateFormat('dd/MM/yyyy').format(widget.expiresAt);
    final daysLeft = widget.expiresAt.difference(DateTime.now()).inDays;

    return GestureDetector(
      onTap: widget.onDismiss,
      child: Material(
        color: Colors.transparent,
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: cs.primary.withAlpha(60),
                  blurRadius: 40,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Lottie animation ─────────────────────────────────────────
                Lottie.asset(
                  'assets/animations/reward.json',
                  controller: _controller,
                  width: 140,
                  height: 140,
                  repeat: false,
                  onLoaded: (comp) {
                    _controller
                      ..duration = comp.duration
                      ..forward();
                  },
                ),

                // ── Gift tag line ─────────────────────────────────────────────
                Text(
                  '🎁 ¡Regalo de ${widget.commerceName}!',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),

                // ── Gift name ─────────────────────────────────────────────────
                Text(
                  widget.giftName,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),

                // ── Expiry badge ──────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: daysLeft <= 2
                        ? Colors.red.withAlpha(20)
                        : cs.primaryContainer.withAlpha(80),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: daysLeft <= 2
                          ? Colors.red.withAlpha(80)
                          : cs.primary.withAlpha(60),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 14,
                        color: daysLeft <= 2 ? Colors.red : cs.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        daysLeft <= 0
                            ? 'Vence hoy'
                            : 'Válido hasta $expiryStr ($daysLeft días)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: daysLeft <= 2 ? Colors.red : cs.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Disclaimer ────────────────────────────────────────────────
                Text(
                  'Muestra este mensaje al cajero para canjear tu regalo',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.outline,
                    fontSize: 11,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),

                // ── Dismiss button ────────────────────────────────────────────
                FilledButton.tonal(
                  onPressed: widget.onDismiss,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('¡Entendido! 🎉'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
