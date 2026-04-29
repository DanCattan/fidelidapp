import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:fidelidapp/core/utils/ui_helpers.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/entities/reward.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// A premium, animated version of the Stamp Card showing active program progress.
/// Features a Liquid Wave progress effect and minimalist aesthetic.
class AnimatedStampCard extends ConsumerStatefulWidget {
  const AnimatedStampCard({
    super.key,
    required this.commerce,
    required this.program,
    this.isCompact = false,
  });

  final Commerce commerce;
  final LoyaltyProgram? program;
  final bool isCompact;

  @override
  ConsumerState<AnimatedStampCard> createState() => _AnimatedStampCardState();
}

class _AnimatedStampCardState extends ConsumerState<AnimatedStampCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _shineAnimation;
  late Animation<double> _waveAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8), 
    )..repeat(); 

    // Mirror Reflection Sweep (Keep it subtle)
    _shineAnimation = Tween<double>(begin: -2.0, end: 4.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.4, curve: Curves.easeInOut),
      ),
    );

    // Constant wave motion
    _waveAnimation = Tween<double>(begin: 0.0, end: 2 * math.pi).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final program = widget.program;
    final commerce = widget.commerce;

    final stamps = commerce.userProgress?.currentStamps ?? 0;
    final total = program?.stampAmount ?? 10;
    final hasRewards = program?.rewards.isNotEmpty ?? false;
    final isFull = stamps >= total && hasRewards;

    final iconData = UiHelpers.getStampIconData(program?.stampIcon);
    final brandColor = program?.brandColor != null
        ? UiHelpers.getColorFromHex(program!.brandColor)
        : theme.colorScheme.primary;

    final remaining = total - stamps > 0 ? total - stamps : 0;
    final progress = (stamps / total).clamp(0.0, 1.0);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final cardRadius = BorderRadius.circular(widget.isCompact ? 16 : 22);

        return Container(
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: cardRadius,
            border: Border.all(color: theme.colorScheme.outlineVariant.withAlpha(50)),
            boxShadow: [
              // Reduced shadow for a cleaner look
              BoxShadow(
                color: Colors.black.withAlpha(8),
                blurRadius: widget.isCompact ? 10 : 20,
                offset: Offset(0, widget.isCompact ? 4 : 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Liquid Progress Wave Background
              Positioned.fill(
                child: CustomPaint(
                  painter: _LiquidWavePainter(
                    color: brandColor.withAlpha(isFull ? 60 : 25),
                    progress: progress,
                    wavePhase: _waveAnimation.value,
                  ),
                ),
              ),

              // Light Glossy Background Gradient
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withAlpha(180),
                        Colors.white.withAlpha(120),
                      ],
                    ),
                  ),
                ),
              ),

              // Main Content
              Padding(
                padding: EdgeInsets.all(widget.isCompact ? 12.0 : 18.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Minimalist Header (Hidden in compact)
                    if (!widget.isCompact)
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isFull ? brandColor : brandColor.withAlpha(15),
                            ),
                            child: Icon(
                              isFull ? Icons.auto_awesome_rounded : Icons.star_rounded,
                              color: isFull ? Colors.white : brandColor,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              isFull ? '¡LISTO PARA CANJEAR!' : 'TARJETA DE CLIENTE',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                                letterSpacing: 2.2,
                                color: brandColor,
                              ),
                            ),
                          ),
                          if (commerce.userProgress != null && commerce.cooldownMinutes > 0)
                            const _CooldownBadge(),
                        ],
                      ),
                    
                    if (!widget.isCompact) const SizedBox(height: 24),

                    // Clean Minimalist Grid
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final double spacing = widget.isCompact ? 6 : 12;
                        final double itemSize = (constraints.maxWidth - (spacing * 4)) / 5;
                        
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          alignment: WrapAlignment.start,
                          children: List.generate(total, (index) {
                            final isStamped = index < stamps;
                            
                            return Container(
                              width: itemSize,
                              height: itemSize,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isStamped ? brandColor : brandColor.withAlpha(15),
                                border: Border.all(
                                  color: isStamped ? Colors.white.withAlpha(100) : Colors.transparent,
                                  width: 1,
                                ),
                              ),
                              child: Center(
                                child: Icon(
                                  iconData,
                                  color: isStamped ? Colors.white : brandColor.withAlpha(30),
                                  size: itemSize * (widget.isCompact ? 0.35 : 0.45),
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),

                    if (!widget.isCompact) const SizedBox(height: 24),

                    // Action Button (Hidden in compact)
                    if (!widget.isCompact)
                      Container(
                        width: double.infinity,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: isFull ? brandColor : Colors.black.withAlpha(8),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: isFull
                                ? () async {
                                    final user = ref.read(authProvider).value;
                                    if (user == null || program == null || !hasRewards) return;

                                    if (commerce.acceptsDonations) {
                                      // Show Choice Dialog
                                      final choice = await showModalBottomSheet<String>(
                                        context: context,
                                        backgroundColor: theme.scaffoldBackgroundColor,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                                        ),
                                        builder: (ctx) => Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 40,
                                                height: 4,
                                                decoration: BoxDecoration(
                                                  color: Colors.grey.withAlpha(50),
                                                  borderRadius: BorderRadius.circular(2),
                                                ),
                                              ),
                                              const SizedBox(height: 24),
                                              Text(
                                                '¿Qué deseas hacer?',
                                                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                                              ),
                                              const SizedBox(height: 12),
                                              Text(
                                                'Has completado tu tarjeta. Puedes disfrutar tu premio o donarlo para ayudar a otros.',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(color: Colors.grey.shade600),
                                              ),
                                              const SizedBox(height: 32),
                                              _buildChoiceButton(
                                                context: ctx,
                                                title: 'Reclamar para mí',
                                                subtitle: 'Generar código para disfrutarlo ahora',
                                                icon: Icons.redeem_rounded,
                                                color: brandColor,
                                                onTap: () => Navigator.pop(ctx, 'redeem'),
                                              ),
                                              const SizedBox(height: 16),
                                              _buildChoiceButton(
                                                context: ctx,
                                                title: 'Donar Recompensa',
                                                subtitle: 'Tu premio se destinará a una causa benéfica',
                                                icon: Icons.favorite_rounded,
                                                color: Colors.redAccent,
                                                onTap: () => Navigator.pop(ctx, 'donate'),
                                              ),
                                              const SizedBox(height: 16),
                                            ],
                                          ),
                                        ),
                                      );

                                      if (choice == 'donate') {
                                        // Final Confirmation Dialog
                                        if (!context.mounted) return;
                                        final confirmed = await showDialog<bool>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                            title: const Text('¿Estás seguro de donar?', style: TextStyle(fontWeight: FontWeight.bold)),
                                            content: const Text('Esta acción no se puede deshacer. Tu generosidad será muy apreciada.'),
                                            actions: [
                                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCELAR')),
                                              ElevatedButton(
                                                onPressed: () => Navigator.pop(ctx, true),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.redAccent,
                                                  foregroundColor: Colors.white,
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                                ),
                                                child: const Text('SÍ, DONAR'),
                                              ),
                                            ],
                                          ),
                                        );

                                        if (confirmed == true && context.mounted) {
                                          await _redeemReward(context, theme, ref, program, program.rewards.first, brandColor, isDonation: true);
                                        }
                                      } else if (choice == 'redeem' && context.mounted) {
                                        await _redeemReward(context, theme, ref, program, program.rewards.first, brandColor, isDonation: false);
                                      }
                                    } else {
                                      // Normal flow
                                      await _redeemReward(context, theme, ref, program, program.rewards.first, brandColor, isDonation: false);
                                    }
                                  }
                                : null,
                            borderRadius: BorderRadius.circular(16),
                            child: Center(
                              child: Text(
                                isFull ? 'CANJEAR RECOMPENSA' : 'FALTAN $remaining SELLOS',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: isFull ? Colors.white : Colors.black26,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.5,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Mirror Reflection Sweep
              Positioned.fill(
                child: IgnorePointer(
                  child: ShaderMask(
                    blendMode: BlendMode.srcATop,
                    shaderCallback: (bounds) {
                      return LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        stops: [
                          _shineAnimation.value - 0.25,
                          _shineAnimation.value,
                          _shineAnimation.value + 0.25,
                        ],
                        colors: [
                          Colors.white.withAlpha(0),
                          Colors.white.withAlpha(isFull ? 180 : 120),
                          Colors.white.withAlpha(0),
                        ],
                      ).createShader(bounds);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: cardRadius,
                        color: Colors.white.withAlpha(0),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChoiceButton({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withAlpha(50)),
          color: color.withAlpha(10),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Future<void> _redeemReward(
    BuildContext context,
    ThemeData theme,
    WidgetRef ref,
    LoyaltyProgram program,
    Reward reward,
    Color brandColor, {
    required bool isDonation,
  }) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final action = isDonation ? 'donate' : 'redeem';

      // Fetch GPS and token in parallel for efficiency
      final results = await Future.wait([
        Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 3),
          ),
        ).then((p) => p as Position?).catchError((_) => null),
        FirebaseFunctions.instance
            .httpsCallable('generateQrToken')
            .call({
              'action': action,
              'programId': program.id,
              'rewardId': reward.id,
            }),
      ]);

      final position = results[0] as Position?;
      final result = results[1] as HttpsCallableResult;
      final secureToken = result.data['token'] as String;

      final qrPayload = jsonEncode({
        'tkn': secureToken,
        'act': action,
        'pId': program.id,
        'rId': reward.id,
        'lat': position?.latitude,
        'lng': position?.longitude,
        'mk': position?.isMocked == true,
        'ts': DateTime.now().millisecondsSinceEpoch,
      });

      if (context.mounted) Navigator.pop(context);

      if (!context.mounted) return;

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: theme.scaffoldBackgroundColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        builder: (ctx) {
          final displayColor = isDonation ? Colors.redAccent : brandColor;
          return Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: displayColor.withAlpha(30),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isDonation ? Icons.favorite_rounded : Icons.redeem_rounded,
                    color: displayColor,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isDonation ? 'Código de Donación' : 'Tu código de Canje',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isDonation
                      ? 'Muestra este código para completar tu donación de: ${reward.name}'
                      : 'Muestra este código al cajero para reclamar: ${reward.name}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: displayColor.withAlpha(30),
                        blurRadius: 40,
                        spreadRadius: -10,
                        offset: const Offset(0, 20),
                      ),
                    ],
                  ),
                  child: GestureDetector(
                    onDoubleTap: () {
                      Clipboard.setData(ClipboardData(text: qrPayload));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Payload de canje copiado al portapapeles.',
                          ),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    child: QrImageView(
                      data: qrPayload,
                      version: QrVersions.auto,
                      size: 240.0,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Válido por 5 minutos',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      );
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar código: ${e.toString()}'),
            backgroundColor: theme.colorScheme.error,
          ),
        );
      }
    }
  }
}

class _LiquidWavePainter extends CustomPainter {
  _LiquidWavePainter({
    required this.color,
    required this.progress,
    required this.wavePhase,
  });

  final Color color;
  final double progress;
  final double wavePhase;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    
    // Liquid wave height with a minimum progress of 5% to ensure it's always visible
    final effectiveProgress = math.max(progress, 0.05);
    final baseHeight = size.height * (1.0 - effectiveProgress);
    final amplitude = 6.0; // Wave wave intensity
    final frequency = 0.015; // Wave frequency

    path.moveTo(0, baseHeight);
    
    for (double x = 0; x <= size.width; x++) {
      final y = baseHeight + math.sin(x * frequency + wavePhase) * amplitude;
      path.lineTo(x, y);
    }

    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.wavePhase != wavePhase;
  }
}

class _CooldownBadge extends ConsumerWidget {
  const _CooldownBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.red.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 12, color: Colors.redAccent),
          SizedBox(width: 4),
          Text(
            'EN ESPERA',
            style: TextStyle(
              color: Colors.redAccent,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
