import 'dart:math';
import 'package:flutter/material.dart';

class ElegantConfetti extends StatefulWidget {
  const ElegantConfetti({
    super.key,
    this.primaryColor,
    this.duration = const Duration(seconds: 4),
  });

  final Color? primaryColor;
  final Duration duration;

  @override
  State<ElegantConfetti> createState() => _ElegantConfettiState();
}

class _ElegantConfettiState extends State<ElegantConfetti>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_Particle> _particles = [];
  final Random _rnd = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(() => setState(_updateParticles))
      ..forward().then((_) {
        if (mounted) {
          // Keep it on the tree, or handle auto-remove outside.
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_particles.isEmpty) {
      _initParticles(MediaQuery.of(context).size);
    }
  }

  void _initParticles(Size size) {
    final colors = [
      widget.primaryColor ?? Theme.of(context).colorScheme.primary,
      const Color(0xFFFFD700), // Gold
      const Color(0xFFC0C0C0), // Silver
      const Color(0xFFFFE066), // Soft Gold
      Theme.of(context).colorScheme.secondary,
    ];

    for (int i = 0; i < 60; i++) {
      // Start near the bottom or center
      final x = size.width / 2 + (_rnd.nextDouble() * 100 - 50);
      final y = size.height * 0.7 + (_rnd.nextDouble() * 100 - 50);

      // Explosive upward velocity
      final vx = (_rnd.nextDouble() * 20 - 10);
      final vy = -(_rnd.nextDouble() * 25 + 10);

      _particles.add(
        _Particle(
          x: x,
          y: y,
          vx: vx,
          vy: vy,
          color: colors[_rnd.nextInt(colors.length)],
          angle: _rnd.nextDouble() * pi * 2,
          angularVelocity: (_rnd.nextDouble() * 0.4 - 0.2),
          size: _rnd.nextDouble() * 6 + 6,
        ),
      );
    }
  }

  void _updateParticles() {
    for (final p in _particles) {
      p.x += p.vx;
      p.y += p.vy;
      p.vy += 0.5; // Gravity
      p.angle += p.angularVelocity;
      p.vx *= 0.98; // Air resistance
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(_particles, _controller.value),
      ),
    );
  }
}

class _Particle {

  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.angle,
    required this.angularVelocity,
    required this.color,
    required this.size,
  });
  double x, y, vx, vy, angle, angularVelocity, size;
  Color color;
}

class _ConfettiPainter extends CustomPainter {

  _ConfettiPainter(this.particles, this.animationValue);
  final List<_Particle> particles;
  final double animationValue;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    
    // Fade out towards the end
    double opacity = 1.0;
    if (animationValue > 0.7) {
      opacity = (1.0 - animationValue) / 0.3;
    }

    for (final p in particles) {
      if (p.y > size.height + 20) continue; // Skip off-screen
      
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.angle);
      
      paint.color = p.color.withValues(alpha: opacity.clamp(0.0, 1.0));
      
      // Draw a small rounded rect representing confetti
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 1.5),
          const Radius.circular(2),
        ),
        paint,
      );
      
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => true;
}
