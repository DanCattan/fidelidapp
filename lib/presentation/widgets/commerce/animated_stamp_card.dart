import 'dart:async';
import 'dart:math' as math;

import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/core/utils/ui_helpers.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/entities/reward.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
                            _CooldownBadge(
                              lastTransactionDate: commerce.userProgress!.lastTransactionDate,
                              cooldownMinutes: commerce.cooldownMinutes,
                            ),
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
                                          _showReadyToRedeemDialog(context, theme, program.rewards.first, isDonation: true);
                                        }
                                      } else if (choice == 'redeem' && context.mounted) {
                                        _showReadyToRedeemDialog(context, theme, program.rewards.first, isDonation: false);
                                      }
                                    } else {
                                      // Normal flow
                                      _showReadyToRedeemDialog(context, theme, program.rewards.first, isDonation: false);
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

  void _showReadyToRedeemDialog(
    BuildContext context,
    ThemeData theme,
    Reward reward, {
    required bool isDonation,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(
              isDonation ? Icons.favorite_rounded : Icons.stars_rounded,
              color: isDonation ? Colors.redAccent : Colors.amber.shade700,
            ),
            const SizedBox(width: 8),
            const Expanded(child: Text('¡Premio Listo!')),
          ],
        ),
        content: Text(
          isDonation
              ? 'Muestra tu código QR de Identidad en la caja para registrar tu donación de:\n\n"${reward.name}"'
              : 'Muestra tu código QR de Identidad al cajero para reclamar tu premio:\n\n"${reward.name}"',
          style: theme.textTheme.bodyLarge,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CERRAR'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              context.go(AppRoutes.qr);
            },
            icon: const Icon(Icons.qr_code_scanner_rounded),
            label: const Text('VER MI QR'),
          ),
        ],
      ),
    );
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
    const amplitude = 6.0; // Wave wave intensity
    const frequency = 0.015; // Wave frequency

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

class _CooldownBadge extends StatefulWidget {
  const _CooldownBadge({
    required this.lastTransactionDate,
    required this.cooldownMinutes,
  });

  final DateTime? lastTransactionDate;
  final int cooldownMinutes;

  @override
  State<_CooldownBadge> createState() => _CooldownBadgeState();
}

class _CooldownBadgeState extends State<_CooldownBadge> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    if (_remaining > Duration.zero) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _calculateRemaining();
      });
    }
  }

  @override
  void didUpdateWidget(covariant _CooldownBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lastTransactionDate != widget.lastTransactionDate ||
        oldWidget.cooldownMinutes != widget.cooldownMinutes) {
      _calculateRemaining();
      if (_remaining > Duration.zero && _timer == null) {
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          _calculateRemaining();
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _calculateRemaining() {
    if (widget.lastTransactionDate == null || widget.cooldownMinutes <= 0) {
      if (mounted && _remaining != Duration.zero) {
        setState(() => _remaining = Duration.zero);
      }
      return;
    }

    final cooldownDuration = Duration(minutes: widget.cooldownMinutes);
    final expiresAt = widget.lastTransactionDate!.add(cooldownDuration);
    final now = DateTime.now();
    
    final remaining = expiresAt.difference(now);
    
    if (remaining.isNegative) {
      _timer?.cancel();
      _timer = null;
      if (mounted && _remaining != Duration.zero) {
        setState(() => _remaining = Duration.zero);
      }
    } else {
      if (mounted) {
        setState(() => _remaining = remaining);
      }
    }
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining <= Duration.zero) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.red.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.timer_outlined, size: 12, color: Colors.redAccent),
          const SizedBox(width: 4),
          Text(
            _formatDuration(_remaining),
            style: const TextStyle(
              color: Colors.redAccent,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

