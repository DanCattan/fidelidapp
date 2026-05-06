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
            padding: const EdgeInsets.all(24.0), // Space for the aura
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: widget.auraType == QrAuraType.goldenReward || widget.auraType == QrAuraType.legendary
                    ? Border.all(color: Colors.amber.shade700, width: 3)
                    : null,
                boxShadow: widget.auraType == QrAuraType.goldenReward || widget.auraType == QrAuraType.legendary
                    ? [BoxShadow(color: Colors.amber.withValues(alpha: 0.5), blurRadius: 20, spreadRadius: 5)]
                    : [],
              ),
              child: QrImageView(
                data: widget.qrData,
                version: QrVersions.auto,
                size: 220.0,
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
    if (auraType != QrAuraType.soloLevelingGift && auraType != QrAuraType.legendary) return;

    final paint = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    // Solo leveling colors
    const baseColor = Color(0xFF1A0033);
    const highlightColor = Color(0xFF00FFFF);
    const shadowColor = Color(0xFF4B0082);

    canvas.save();
    
    // Draw base shadow glow
    paint.color = baseColor.withValues(alpha: 0.6);
    canvas.drawRect(rect.inflate(15 * math.sin(progress * 2 * math.pi)), paint);
    
    // Draw wispy shadow particles
    final random = math.Random(42); // Deterministic seed for stable particles
    for (int i = 0; i < 20; i++) {
      final offsetX = random.nextDouble() * size.width;
      final offsetY = random.nextDouble() * size.height;
      
      // Move particles upwards
      final currentY = (offsetY - (progress * size.height * 0.5)) % size.height;
      
      // Pulse opacity
      final opacity = 0.3 + 0.5 * math.sin(progress * 2 * math.pi + i);
      
      paint.color = i % 3 == 0 ? highlightColor.withValues(alpha: opacity) : shadowColor.withValues(alpha: opacity);
      
      final particleSize = 4.0 + random.nextDouble() * 6.0;
      canvas.drawCircle(Offset(offsetX, currentY), particleSize, paint);
    }
    
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AuraPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.auraType != auraType;
  }
}
