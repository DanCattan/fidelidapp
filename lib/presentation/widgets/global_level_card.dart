import 'dart:math' as math;
import 'package:fidelidapp/domain/entities/client.dart';
import 'package:fidelidapp/domain/entities/client_tier.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

/// A unified widget to display the Global Level of a Client across the app.
/// Supports [isCompact] mode for Dashboards and full mode for Profile screens.
/// Now features a dynamic "carbonated" bubble effect.
class GlobalLevelCard extends StatefulWidget {
  const GlobalLevelCard({
    super.key,
    required this.client,
    this.isCompact = false,
  });

  final Client client;
  final bool isCompact;

  @override
  State<GlobalLevelCard> createState() => _GlobalLevelCardState();
}

class _GlobalLevelCardState extends State<GlobalLevelCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_Bubble> _bubbles = [];
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    // Initialize a few bubbles
    for (int i = 0; i < 8; i++) {
      _bubbles.add(_generateBubble(isInitial: true));
    }
  }

  _Bubble _generateBubble({bool isInitial = false}) {
    return _Bubble(
      x: _random.nextDouble(),
      y: isInitial ? _random.nextDouble() : 1.2, // Start below if not initial
      size: 2.0 + _random.nextDouble() * 4.0,
      speed: 0.1 + _random.nextDouble() * 0.2,
      opacity: 0.1 + _random.nextDouble() * 0.3,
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
    final isDark = theme.brightness == Brightness.dark;

    final client = widget.client;
    final currentTier = client.tier;
    final totalPoints = client.totalPoints;
    final nextTierPoints = currentTier.nextTierPoints;
    final minPoints = currentTier.minPoints;

    double progress = 1.0;
    if (nextTierPoints > 0) {
      final totalNeeded = (nextTierPoints - minPoints).toDouble();
      final currentProgress = (totalPoints - minPoints).toDouble();
      progress = (currentProgress / totalNeeded).clamp(0.0, 1.0);
    }

    final tierColors = {
      'novato': [const Color(0xFF78909C), const Color(0xFF546E7A)],
      'explorador': [const Color(0xFF26A69A), const Color(0xFF00695C)],
      'oro': [const Color(0xFFFFB300), const Color(0xFFE65100)],
      'platino': [const Color(0xFF00BCD4), const Color(0xFF006064)],
      'diamante': [const Color(0xFF9C27B0), const Color(0xFF311B92)],
      'leyenda': [const Color(0xFFFF6F00), const Color(0xFFB71C1C)],
    };

    final colors = tierColors[currentTier.name] ??
        [const Color(0xFF78909C), const Color(0xFF546E7A)];

    final icon = switch (currentTier) {
      ClientTier.leyenda => Icons.auto_awesome_rounded,
      ClientTier.diamante => Icons.diamond_rounded,
      ClientTier.platino => Icons.workspace_premium_rounded,
      ClientTier.oro => Icons.emoji_events_rounded,
      ClientTier.explorador => Icons.explore_rounded,
      ClientTier.novato => Icons.person_outline_rounded,
    };

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Update bubbles
        for (int i = 0; i < _bubbles.length; i++) {
          final b = _bubbles[i];
          b.y -= b.speed * 0.01;
          if (b.y < -0.2) {
            _bubbles[i] = _generateBubble();
          }
        }

        if (widget.isCompact) {
          return _buildCompact(context, colors, icon, totalPoints, currentTier);
        }

        return _buildFull(
            context, colors, icon, totalPoints, currentTier, progress, nextTierPoints, isDark);
      },
    );
  }

  Widget _buildCompact(
    BuildContext context,
    List<Color> colors,
    IconData icon,
    int points,
    ClientTier tier,
  ) {
    return Material(
      elevation: 8,
      shadowColor: colors[0].withAlpha(100),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 88,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          children: [
            // Bubble Layer
            Positioned.fill(
              child: CustomPaint(
                painter: _BubblesPainter(bubbles: _bubbles, color: Colors.white),
              ),
            ),
            Positioned(
              right: -16,
              top: -16,
              child: Icon(icon, size: 110, color: Colors.white.withAlpha(18)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withAlpha(25),
                      border: Border.all(color: Colors.white.withAlpha(70), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: colors[0].withAlpha(120),
                          blurRadius: 16,
                          spreadRadius: 2,
                        )
                      ],
                    ),
                    child: Icon(icon, color: Colors.white, size: 28),
                  ),
                  const Gap(16),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NIVEL GLOBAL',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.0,
                            color: Colors.white.withAlpha(180),
                          ),
                        ),
                        Text(
                          tier.label.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.0,
                            color: Colors.white,
                            height: 1.1,
                            shadows: [
                              Shadow(
                                color: Colors.black26,
                                offset: Offset(0, 2),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$points',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'PUNTOS',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          color: Colors.white.withAlpha(180),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFull(
    BuildContext context,
    List<Color> colors,
    IconData icon,
    int points,
    ClientTier tier,
    double progress,
    int nextTierPoints,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          colors: [
            colors[0].withAlpha(isDark ? 50 : 20),
            colors[1].withAlpha(isDark ? 30 : 10),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: colors[0].withAlpha(isDark ? 80 : 40),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            // Bubble Layer
            Positioned.fill(
              child: CustomPaint(
                painter: _BubblesPainter(
                  bubbles: _bubbles,
                  color: isDark ? colors[0] : colors[0].withAlpha(100),
                ),
              ),
            ),
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors[0].withAlpha(40),
                ),
              ),
            ),
            Positioned(
              bottom: -20,
              left: -20,
              child: Icon(
                Icons.stars_rounded,
                size: 100,
                color: colors[0].withAlpha(15),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'NIVEL GLOBAL',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.0,
                              color: colors[0].withAlpha(200),
                            ),
                          ),
                          const Gap(4),
                          Text(
                            tier.label.toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                              letterSpacing: 2.0,
                              color: colors[0],
                              shadows: [
                                Shadow(
                                  color: colors[0].withAlpha(80),
                                  offset: const Offset(0, 1),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: colors),
                          boxShadow: [
                            BoxShadow(
                              color: colors[0].withAlpha(100),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(icon, color: Colors.white, size: 24),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$points',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'PUNTOS FIDELIDAPP',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: theme.hintColor,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                      if (nextTierPoints > 0)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${nextTierPoints - points}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: colors[0],
                              ),
                            ),
                            Text(
                              'PARA EL SIGUIENTE',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                color: theme.hintColor,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const Gap(16),
                  Stack(
                    children: [
                      Container(
                        height: 8,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: colors[0].withAlpha(40),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: progress,
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: colors),
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: [
                              BoxShadow(
                                color: colors[0].withAlpha(80),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble {
  double x; // 0.0 to 1.0
  double y; // 0.0 to 1.0 (can go outside)
  double size;
  double speed;
  double opacity;

  _Bubble({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
  });
}

class _BubblesPainter extends CustomPainter {
  final List<_Bubble> bubbles;
  final Color color;

  _BubblesPainter({required this.bubbles, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill;

    for (var b in bubbles) {
      paint.color = color.withAlpha((b.opacity * 255).toInt());
      canvas.drawCircle(
        Offset(b.x * size.width, b.y * size.height),
        b.size,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BubblesPainter oldDelegate) => true;
}
