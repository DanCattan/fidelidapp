import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/core/utils/ui_helpers.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/entities/reward.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sensors_plus/sensors_plus.dart';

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
  StreamSubscription<AccelerometerEvent>? _accelSubscription;
  double _tiltX = 0.0;
  double _tiltY = 0.0;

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

    if (widget.program?.customization?.holographicEnabled == true) {
      _startSensors();
    }
  }

  void _startSensors() {
    _accelSubscription = accelerometerEventStream().listen((event) {
      if (!mounted) return;
      setState(() {
        _tiltX = lerpDouble(_tiltX, event.x, 0.2) ?? 0.0;
        _tiltY = lerpDouble(_tiltY, event.y, 0.2) ?? 0.0;
      });
    });
  }

  @override
  void dispose() {
    _accelSubscription?.cancel();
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
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: cardRadius,
            border: Border.all(
              color: isFull 
                  ? brandColor.withAlpha((150 + 100 * math.sin(_waveAnimation.value)).toInt().clamp(0, 255))
                  : theme.colorScheme.outlineVariant.withAlpha(50),
              width: isFull ? 2.5 : 1.0,
            ),
            boxShadow: [
              // Reduced shadow for a cleaner look
              BoxShadow(
                color: Colors.black.withAlpha(8),
                blurRadius: widget.isCompact ? 6 : 10,
                spreadRadius: 1,
                offset: Offset(0, widget.isCompact ? 4 : 8),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // ── Solar Aura Background ──
              if (isFull)
                Positioned.fill(
                  child: OverflowBox(
                    maxWidth: 600,
                    maxHeight: 600,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) => CustomPaint(
                        painter: _SolarAuraPainter(
                          color: brandColor,
                          progress: _waveAnimation.value / (2 * math.pi),
                          auraStyle: program?.customization?.auraStyle ?? 'solar',
                        ),
                      ),
                    ),
                  ),
                ),
              
              ClipRRect(
                borderRadius: cardRadius,
                child: Stack(
                children: [
              // Layer 1: Solid Color or Gradient (from Customization)
              if (program?.customization?.backgroundType == 'gradient')
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [brandColor.withAlpha(20), brandColor.withAlpha(80)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),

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

              // Layer 3: Holographic Effect (PRO)
              if (program?.customization?.holographicEnabled == true)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _HolographicPainter(tiltX: _tiltX, tiltY: _tiltY),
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
                                child: program?.customization?.customStampUrl != null && program!.customization!.customStampUrl!.isNotEmpty
                                  ? Opacity(
                                      opacity: isStamped ? 1.0 : 0.3,
                                      child: ColorFiltered(
                                        colorFilter: isStamped 
                                          ? const ColorFilter.mode(Colors.transparent, BlendMode.multiply)
                                          : ColorFilter.mode(brandColor.withAlpha(80), BlendMode.srcATop),
                                        child: Image.network(
                                          program.customization!.customStampUrl!,
                                          width: itemSize * (widget.isCompact ? 0.45 : 0.6),
                                          height: itemSize * (widget.isCompact ? 0.45 : 0.6),
                                          fit: BoxFit.contain,
                                          errorBuilder: (ctx, err, st) => Icon(
                                            iconData,
                                            color: isStamped ? Colors.white : brandColor.withAlpha(30),
                                            size: itemSize * (widget.isCompact ? 0.35 : 0.45),
                                          ),
                                        ),
                                      ),
                                    )
                                  : Icon(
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
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(10),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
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
      barrierColor: Colors.black.withAlpha(150),
      builder: (ctx) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDonation 
                  ? [theme.colorScheme.surface, theme.colorScheme.surface.withRed(255).withGreen(200).withAlpha(100)]
                  : [theme.colorScheme.surface, theme.colorScheme.surface.withAlpha(200)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: isDonation ? Colors.redAccent.withAlpha(100) : Colors.amber.withAlpha(100),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isDonation ? Colors.redAccent : Colors.amber).withAlpha(20),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: (isDonation ? Colors.redAccent : Colors.amber).withAlpha(40),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isDonation ? Icons.favorite_rounded : Icons.workspace_premium_rounded,
                    size: 48,
                    color: isDonation ? Colors.redAccent : Colors.amber,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  isDonation ? '¡Donación Lista!' : '¡Premio Desbloqueado!',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  reward.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: isDonation ? Colors.redAccent : Colors.amber,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  isDonation
                    ? 'Muestra tu código QR de Identidad en la caja para registrar tu noble gesto.'
                    : 'Muestra tu código QR de Identidad al cajero para reclamar tu premio.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.go('${AppRoutes.qr}?commerceId=${widget.commerce.id}');
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: isDonation ? Colors.redAccent : Colors.amber.shade600,
                      foregroundColor: isDonation ? Colors.white : Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('MOSTRAR MI QR', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Quizás más tarde', style: TextStyle(color: theme.colorScheme.outline)),
                ),
              ],
            ),
          ),
        ),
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

class _SolarAuraPainter extends CustomPainter {
  _SolarAuraPainter({required this.color, required this.progress, required this.auraStyle});
  final Color color;
  final double progress;
  final String auraStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final baseRadius = math.min(size.width, size.height) * 0.2;
    
    // Core glow
    final paint = Paint()
      ..color = auraStyle == 'ethereal' ? Colors.black.withAlpha(50) : color.withAlpha(30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawCircle(center, baseRadius * 1.5, paint);

    // Beams (Organic Rays)
    final rayCount = auraStyle == 'neon' ? 12 : 18;
    for (int i = 0; i < rayCount; i++) {
      final random = math.Random(i + 42);
      final angle = (i * 2 * math.pi / rayCount) + (progress * 2 * math.pi * (auraStyle == 'neon' ? 0.2 : 0.05));
      
      // Organic variation
      final lengthVar = auraStyle == 'neon' ? 0.0 : 0.4 * math.sin(progress * 2 * math.pi + i * 2.0);
      final rayLength = baseRadius * ((auraStyle == 'neon' ? 1.5 : 2.0) + random.nextDouble() * 1.5 + lengthVar);
      final rayWidth = auraStyle == 'neon' 
          ? (2.0 + random.nextDouble() * 4.0)
          : (4.0 + random.nextDouble() * 10.0) * (0.8 + 0.2 * math.sin(progress * math.pi));

      Color rayColor = color;
      if (auraStyle == 'neon') {
         rayColor = i % 2 == 0 ? Colors.cyanAccent : Colors.pinkAccent;
      } else if (auraStyle == 'ethereal') {
         rayColor = Colors.deepPurple.withAlpha(150);
      }

      final rayPaint = Paint()
        ..shader = RadialGradient(
          colors: [rayColor.withAlpha(auraStyle == 'neon' ? 150 : 80), rayColor.withAlpha(0)],
          stops: const [0.4, 1.0], // Adjusted for better falloff without MaskFilter
        ).createShader(Rect.fromCircle(center: center, radius: rayLength))
        ..strokeWidth = rayWidth
        ..strokeCap = auraStyle == 'neon' ? StrokeCap.square : StrokeCap.round;

      final endOffset = Offset(
        center.dx + rayLength * math.cos(angle),
        center.dy + rayLength * math.sin(angle),
      );

      canvas.drawLine(center, endOffset, rayPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SolarAuraPainter oldDelegate) => true;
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

class _HolographicPainter extends CustomPainter {
  _HolographicPainter({required this.tiltX, required this.tiltY});
  final double tiltX;
  final double tiltY;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Limit tilt effect to a reasonable bound
    final clampedX = tiltX.clamp(-9.8, 9.8) / 9.8;
    final clampedY = tiltY.clamp(-9.8, 9.8) / 9.8;

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment(clampedX, clampedY),
        end: Alignment(-clampedX, -clampedY),
        colors: [
          Colors.white.withAlpha(0),
          Colors.white.withAlpha(40),
          const Color(0xFF00FFFF).withAlpha(30),
          const Color(0xFFFF00FF).withAlpha(30),
          Colors.white.withAlpha(0),
        ],
        stops: const [0.0, 0.4, 0.5, 0.6, 1.0],
      ).createShader(rect)
      ..blendMode = BlendMode.screen;

    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _HolographicPainter oldDelegate) =>
      tiltX != oldDelegate.tiltX || tiltY != oldDelegate.tiltY;
}

