// lib/presentation/widgets/surprise_gift_overlay.dart
// ─────────────────────────────────────────────────────────────────────────────
// Premium Card Reveal overlay shown when a client receives a surprise gift.
// Minimal, vibrant, and elegant.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';
import 'package:fidelidapp/presentation/widgets/animations/elegant_confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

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
    HapticFeedback.heavyImpact();
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar regalo',
      barrierColor: Colors.black.withAlpha(200),
      transitionDuration: const Duration(milliseconds: 600),
      transitionBuilder: (_, animation, __, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Smooth glass background
            const Positioned.fill(child: IgnorePointer(child: ElegantConfetti())),
            ScaleTransition(
              scale: CurvedAnimation(parent: animation, curve: Curves.easeOutExpo),
              child: FadeTransition(opacity: animation, child: child),
            ),
          ],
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
  late final AnimationController _cardController;
  late final Animation<double> _breatheAnimation;

  @override
  void initState() {
    super.initState();
    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _breatheAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _cardController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _cardController.dispose();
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
          child: AnimatedBuilder(
            animation: _breatheAnimation,
            builder: (context, child) => Transform.scale(
              scale: _breatheAnimation.value,
              child: child,
            ),
            child: Container(
              width: MediaQuery.of(context).size.width * 0.85,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: const LinearGradient(
                  colors: [AppColors.accent, Color(0xFFF9A826)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withAlpha(120),
                    blurRadius: 40,
                    spreadRadius: 8,
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  color: cs.surface, // Clean inner body
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Premium 3D Icon Glow
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent.withAlpha(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withAlpha(50),
                            blurRadius: 30,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.card_giftcard_rounded,
                        size: 64,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: 32),

                    Text(
                      '¡WOW!',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    Text(
                      'Regalo Sorpresa',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Text(
                      widget.giftName,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppColors.accent,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),

                    Text(
                      'Cortesía de ${widget.commerceName}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),

                    // Expiry badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: daysLeft <= 2
                            ? Colors.red.withAlpha(20)
                            : cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 16,
                            color: daysLeft <= 2 ? Colors.red : cs.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            daysLeft <= 0
                                ? 'Debe usarse HOY'
                                : 'Válido hasta $expiryStr',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: daysLeft <= 2 ? Colors.red : cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    FilledButton.tonal(
                      onPressed: widget.onDismiss,
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: cs.onPrimary,
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),
                      child: const Text(
                        '¡Impresionante! 🎉',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
