import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

enum QrAuraType {
  none,
  goldenReward,
  soloLevelingGift,
  legendary,
}

class AuraQrCode extends StatefulWidget {
  const AuraQrCode({
    super.key,
    required this.qrData,
    this.auraType = QrAuraType.none,
  });

  final String qrData;
  final QrAuraType auraType;

  @override
  State<AuraQrCode> createState() => _AuraQrCodeState();
}

class _AuraQrCodeState extends State<AuraQrCode> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _AuraPainter(
            auraType: widget.auraType,
            progress: _controller.value,
          ),
          child: Padding(
            padding: const EdgeInsets.all(32.0), // Increased padding to prevent clipping of the aura
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: widget.auraType == QrAuraType.goldenReward || widget.auraType == QrAuraType.legendary
                    ? Border.all(color: Colors.amber.shade700.withValues(alpha: 0.8), width: 2)
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 20,
                    spreadRadius: 0,
                    offset: const Offset(0, 10),
                  ),
                  if (widget.auraType == QrAuraType.goldenReward || widget.auraType == QrAuraType.legendary)
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.3),
                      blurRadius: 30,
                      spreadRadius: 2,
                    ),
                ],
              ),
              child: QrImageView(
                data: widget.qrData,
                version: QrVersions.auto,
                size: 260.0, // Enlarged QR code
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
                dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AuraPainter extends CustomPainter {
  const _AuraPainter({required this.auraType, required this.progress});

  final QrAuraType auraType;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (auraType == QrAuraType.none) return;

    final paint = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    final center = rect.center;
    final baseRadius = math.min(size.width, size.height) * 0.45;

    if (auraType == QrAuraType.goldenReward || auraType == QrAuraType.legendary) {
      const goldColor = Color(0xFFFFD700);
      
      // 1. Subtle core glow
      paint.color = goldColor.withValues(alpha: 0.1);
      canvas.drawCircle(center, baseRadius * 1.2, paint);

      // 2. Solar Rays (Haz de luces dinámicos)
      final rayCount = 16;
      for (int i = 0; i < rayCount; i++) {
        final random = math.Random(i + 77);
        final angle = (i * 2 * math.pi / rayCount) + (progress * 2 * math.pi * 0.05);
        
        // Organic length and width variation
        final lengthVar = 0.3 * math.sin(progress * 2 * math.pi + i * 2.0);
        final rayLength = baseRadius * (1.1 + random.nextDouble() * 0.4 + lengthVar);
        final rayWidth = (2.0 + random.nextDouble() * 5.0) * (0.8 + 0.2 * math.sin(progress * math.pi));

        final rayPaint = Paint()
          ..shader = RadialGradient(
            colors: [
              goldColor.withValues(alpha: 0.4),
              goldColor.withValues(alpha: 0.0),
            ],
            stops: const [0.4, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: rayLength))
          ..strokeWidth = rayWidth
          ..strokeCap = StrokeCap.round;

        final endOffset = Offset(
          center.dx + rayLength * math.cos(angle),
          center.dy + rayLength * math.sin(angle),
        );

        canvas.drawLine(center, endOffset, rayPaint);
      }
    }

    if (auraType == QrAuraType.soloLevelingGift || auraType == QrAuraType.legendary) {
      final baseColor = auraType == QrAuraType.legendary 
          ? const Color(0xFFFFD700) 
          : const Color(0xFF1A0033);
      final highlightColor = auraType == QrAuraType.legendary 
          ? const Color(0xFFFFFFFF) 
          : const Color(0xFF00FFFF);

      // Shadow Atmospheric Pulse
      for (int i = 0; i < 6; i++) {
        final angle = (i * 2 * math.pi / 6) - (progress * 2 * math.pi * 0.08);
        final length = baseRadius * (1.2 + 0.5 * math.sin(progress * math.pi + i));
        
        final beamPaint = Paint()
          ..shader = RadialGradient(
            colors: [(i % 2 == 0 ? highlightColor : baseColor).withAlpha((38 * math.sin(progress * math.pi + i)).toInt().abs().clamp(0, 255)), Colors.transparent],
            stops: const [0.5, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: length))
          ..strokeWidth = 25.0
          ..strokeCap = StrokeCap.round;

        final endOffset = Offset(
          center.dx + length * math.cos(angle),
          center.dy + length * math.sin(angle),
        );
        canvas.drawLine(center, endOffset, beamPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AuraPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.auraType != auraType;
  }
}
