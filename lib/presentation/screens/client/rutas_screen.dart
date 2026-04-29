import 'dart:math' as math;

import 'package:fidelidapp/core/services/location_service.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/gamification/gamification_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

class RutasScreen extends ConsumerStatefulWidget {
  const RutasScreen({super.key});

  @override
  ConsumerState<RutasScreen> createState() => _RutasScreenState();
}

class _RutasScreenState extends ConsumerState<RutasScreen>
    with SingleTickerProviderStateMixin {
  String _selectedCategory = 'Cafetería';
  late final ScrollController _scrollController;
  late final AnimationController _pulseController;
  final ValueNotifier<double> _scrollOffset = ValueNotifier(0.0);

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Cafetería', 'icon': Icons.local_cafe_rounded},
    {'name': 'Ropa', 'icon': Icons.checkroom_rounded},
    {'name': 'Hogar', 'icon': Icons.home_rounded},
    {'name': 'Salud', 'icon': Icons.favorite_rounded},
    {'name': 'Otros', 'icon': Icons.more_horiz_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()
      ..addListener(() {
        _scrollOffset.value = _scrollController.offset;
      });
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _pulseController.dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final commercesAsync = ref.watch(activeCommercesProvider);
    final progressAsync = ref.watch(clientProgressStreamProvider);
    final theme = Theme.of(context);

    // Earth Tone / Comfort Palette
    const bgSoft = Color(0xFFF9F7F2); // Warm white
    const accentClay = Color(0xFFD2691E);
    const textDark = Color(0xFF2C1810);

    return Scaffold(
      backgroundColor: bgSoft,
      body: Stack(
        children: [
          // ── Arica Line Art Background (Parallax) ──────────────────────────
          ValueListenableBuilder<double>(
            valueListenable: _scrollOffset,
            builder: (context, offset, child) {
              return Positioned(
                top: -offset * 0.2, // Parallax speed factor
                left: 0,
                right: 0,
                bottom: -200, // Extra space for parallax
                child: Opacity(
                  opacity: 0.15,
                  child: Image.asset(
                    'assets/images/arica_line_art.png',
                    fit: BoxFit.cover,
                  ),
                ),
              );
            },
          ),

          CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar(
                expandedHeight: 100,
                collapsedHeight: 60,
                title: Text(
                  'CAMINO REAL',
                  style: theme.textTheme.titleMedium?.copyWith(
                    letterSpacing: 2,
                    fontWeight: FontWeight.w900,
                    color: textDark,
                  ),
                ),
                centerTitle: true,
                pinned: true,
                backgroundColor: bgSoft.withAlpha(200),
                elevation: 0,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: textDark.withAlpha(20),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ── Soft Category Selector ──────────────────────────────────────
              SliverToBoxAdapter(
                child: Container(
                  height: 60,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
                      final isSelected = _selectedCategory == cat['name'];
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: GestureDetector(
                          onTap: () => setState(
                            () => _selectedCategory = cat['name'] as String,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              color: isSelected
                                  ? accentClay
                                  : Colors.white.withAlpha(180),
                              border: Border.all(
                                color: isSelected
                                    ? accentClay
                                    : textDark.withAlpha(30),
                                width: 1.5,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: accentClay.withAlpha(60),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  cat['icon'] as IconData,
                                  size: 18,
                                  color: isSelected
                                      ? Colors.white
                                      : textDark.withAlpha(150),
                                ),
                                const Gap(10),
                                Text(
                                  cat['name'] as String,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : textDark.withAlpha(150),
                                    fontWeight: isSelected
                                        ? FontWeight.w900
                                        : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              commercesAsync.when(
                loading: () => const SliverFillRemaining(
                  child: Center(child: AppLoadingIndicator()),
                ),
                error: (e, _) => SliverFillRemaining(
                  child: Center(
                    child: Text(
                      'Error: $e',
                      style: const TextStyle(color: textDark),
                    ),
                  ),
                ),
                data: (allCommerces) {
                  final userCity = ref.watch(userLocationProvider).value?.city.trim().toLowerCase() ?? '';
                  
                  final commerces = allCommerces.where((c) {
                    final categoryMatch = c.category == _selectedCategory;
                    final commerceCity = (c.city ?? '').trim().toLowerCase();
                    
                    // Robust city match: ignore if either is empty
                    bool cityMatch = false;
                    if (commerceCity.isNotEmpty && userCity.isNotEmpty) {
                      cityMatch = commerceCity == userCity;
                    }
                    
                    return categoryMatch && cityMatch;
                  }).toList();
                  final visitedIds =
                      progressAsync.asData?.value
                          .map((p) => p.commerceId)
                          .toSet() ??
                      {};
                  final visitedCommerces = commerces
                      .where((c) => visitedIds.contains(c.id))
                      .toList();

                  const total = 10;

                  return SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // 1. Background Path (Bottom-most)
                          Positioned.fill(
                            child: AnimatedBuilder(
                              animation: _pulseController,
                              builder: (context, child) {
                                return CustomPaint(
                                  painter: _CaminoRealPainter(
                                    itemCount: total,
                                    pulseValue: _pulseController.value,
                                  ),
                                );
                              },
                            ),
                          ),

                          // 2. Journey Nodes
                          Column(
                            children: List.generate(total, (index) {
                              final isVisited = index < visitedCommerces.length;
                              final commerce = isVisited
                                  ? visitedCommerces[index]
                                  : null;
                              final double alignment = math.sin(index * 1.5) * 0.7;

                              return Container(
                                height: 160,
                                alignment: Alignment(alignment, 0),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 40,
                                ),
                                child: _JourneyNode(
                                  commerce: commerce,
                                  isVisited: isVisited,
                                  index: index + 1,
                                  scrollOffset: _scrollOffset,
                                  nodeIndex: index,
                                ),
                              );
                            }),
                          ),

                          // 3. Landmark Markers (Top-most for interactivity)
                          const _LandmarkMarker(
                            top: 150,
                            alignment: -0.85,
                            icon: Icons.terrain_rounded,
                            label: 'Morro de Arica',
                            description: 'Centinela histórico frente al mar.',
                            longDescription:
                                'El Morro de Arica es un cerro costero que se alza unos 130 metros sobre el nivel del mar. Fue el escenario de la Batalla de Arica en 1880 y es un símbolo de identidad y orgullo para la ciudad.',
                            images: [
                              'https://images.unsplash.com/photo-1589407624bb1-6789b9104505?w=1200',
                              'https://images.unsplash.com/photo-1589134950346-7c0f18820461?w=1200',
                              'https://images.unsplash.com/photo-1589254065878-42c9da997008?w=1200',
                            ],
                          ),
                          const _LandmarkMarker(
                            top: 600,
                            alignment: 0.85,
                            icon: Icons.history_edu_rounded,
                            label: 'Cultura Chinchorro',
                            description: 'Legado de las momias más antiguas.',
                            longDescription:
                                'La Cultura Chinchorro habitó la costa del desierto de Atacama hace más de 7.000 años. Son conocidos por sus rituales de momificación artificial, Patrimonio Mundial de la UNESCO.',
                            images: [
                              'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=1200',
                              'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=1200',
                              'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=1200',
                            ],
                          ),
                          const _LandmarkMarker(
                            top: 1200,
                            alignment: -0.8,
                            icon: Icons.park_rounded,
                            label: 'Valle de Azapa',
                            description: 'Oasis milenario de olivos y sol.',
                            longDescription:
                                'El Valle de Azapa es un valle fértil famoso por su producción de aceitunas y por albergar el Museo Arqueológico de San Miguel, guardián de tesoros milenarios.',
                            images: [
                              'https://images.unsplash.com/photo-1500382017468-9049fed747ef?w=1200',
                              'https://images.unsplash.com/photo-1441974231531-c6227db76b6e?w=1200',
                              'https://images.unsplash.com/photo-1502082553048-f009c37129b9?w=1200',
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SliverGap(100),
            ],
          ),
        ],
      ),
    );
  }
}

class _LandmarkMarker extends StatelessWidget {
  const _LandmarkMarker({
    required this.top,
    required this.alignment,
    required this.icon,
    required this.label,
    required this.description,
    required this.longDescription,
    required this.images,
  });

  final double top;
  final double alignment;
  final IconData icon;
  final String label;
  final String description;
  final String longDescription;
  final List<String> images;

  @override
  Widget build(BuildContext context) {
    const accentClay = Color(0xFFD2691E);
    const textDark = Color(0xFF2C1810);

    return Positioned(
      top: top,
      left: 0,
      right: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Align(
          alignment: Alignment(alignment, 0),
          child: GestureDetector(
            onTap: () => context.push(
              '/landmark-detail',
              extra: {
                'label': label,
                'description': description,
                'longDescription': longDescription,
                'images': images,
              },
            ),
            behavior: HitTestBehavior.opaque,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: alignment < 0
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.end,
              children: [
                // Heritage Badge Style
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                      bottomLeft: Radius.circular(4),
                      bottomRight: Radius.circular(20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: textDark.withAlpha(15),
                        blurRadius: 20,
                        offset: const Offset(4, 10),
                      ),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: accentClay.withAlpha(40),
                        width: 1,
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(4),
                        bottomRight: Radius.circular(16),
                      ),
                    ),
                    child: Icon(icon, color: accentClay, size: 22),
                  ),
                ),
                const Gap(10),
                // Text Content
                Column(
                  crossAxisAlignment: alignment < 0
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.end,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: const TextStyle(
                        color: textDark,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Gap(2),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 180),
                      child: Text(
                        description,
                        textAlign: alignment < 0
                            ? TextAlign.left
                            : TextAlign.right,
                        style: TextStyle(
                          color: textDark.withAlpha(140),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JourneyNode extends StatelessWidget {
  const _JourneyNode({
    required this.commerce,
    required this.isVisited,
    required this.index,
    required this.scrollOffset,
    required this.nodeIndex,
  });

  final Commerce? commerce;
  final bool isVisited;
  final int index;
  final ValueListenable<double> scrollOffset;
  final int nodeIndex;

  @override
  Widget build(BuildContext context) {
    const accentClay = Color(0xFFD2691E);
    const textDark = Color(0xFF2C1810);

    return ValueListenableBuilder<double>(
      valueListenable: scrollOffset,
      builder: (context, offset, child) {
        // Dynamic scale and elevation based on viewport position
        final nodeY = nodeIndex * 160.0 + 100.0; // Estimate
        final distanceFromCenter = (offset + 300 - nodeY).abs();
        final scaleFactor = (1.0 - (distanceFromCenter / 600)).clamp(0.85, 1.1);
        final elevationFactor = (1.0 - (distanceFromCenter / 600)).clamp(
          0.0,
          1.0,
        );

        return Transform.scale(
          scale: scaleFactor,
          child: GestureDetector(
            onTap: isVisited && commerce != null
                ? () => context.push('/commerce-detail', extra: commerce)
                : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isVisited
                        ? Colors.white
                        : Colors.white.withAlpha(200),
                    boxShadow: [
                      BoxShadow(
                        color: (isVisited ? accentClay : Colors.black)
                            .withAlpha((40 + (20 * elevationFactor)).toInt()),
                        blurRadius: 15 + (10 * elevationFactor),
                        spreadRadius: 2 + (2 * elevationFactor),
                        offset: Offset(0, 8 + (4 * elevationFactor)),
                      ),
                    ],
                    border: Border.all(
                      color: isVisited ? accentClay : Colors.white,
                      width: 3,
                    ),
                  ),
                  child: ClipOval(
                    child: isVisited && commerce != null
                        ? Hero(
                            tag: 'journey-${commerce!.id}',
                            child: CachedNetworkImage(
                              imageUrl: commerce!.logoUrl ?? '',
                              fit: BoxFit.cover,
                              placeholder: (_, __) => const Icon(
                                Icons.storefront_rounded,
                                color: Colors.grey,
                              ),
                            ),
                          )
                        : Container(
                            color: Colors.grey.withAlpha(30),
                            child: Center(
                              child: Text(
                                '$index',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 24,
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
                const Gap(8),
                if (isVisited && commerce != null)
                  Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accentClay,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        commerce!.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                else
                  Text(
                    'RECUERDO',
                    style: TextStyle(
                      color: textDark.withAlpha(80),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CaminoRealPainter extends CustomPainter {
  const _CaminoRealPainter({required this.itemCount, required this.pulseValue});

  final int itemCount;
  final double pulseValue;

  @override
  void paint(Canvas canvas, Size size) {
    const accentClay = Color(0xFFD2691E);

    final paint = Paint()
      ..color = accentClay.withAlpha(40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    final path = Path();
    const stepHeight = 160.0;

    path.moveTo(
      size.width / 2 + (math.sin(0 * 1.5) * 0.7 * (size.width / 2 - 40)),
      0,
    );

    for (int i = 0; i < itemCount; i++) {
      final y = (i * stepHeight) + (stepHeight / 2);
      final x =
          size.width / 2 + (math.sin(i * 1.5) * 0.7 * (size.width / 2 - 40));

      if (i == 0) {
        path.lineTo(x, y);
      } else {
        final prevY = ((i - 1) * stepHeight) + (stepHeight / 2);
        final prevX =
            size.width / 2 +
            (math.sin((i - 1) * 1.5) * 0.7 * (size.width / 2 - 40));

        path.cubicTo(
          prevX,
          prevY + stepHeight / 2,
          x,
          y - stepHeight / 2,
          x,
          y,
        );
      }
    }

    // Draw main path
    canvas.drawPath(path, paint);

    // Draw thin dashed center line with pulse effect
    final dashPaint = Paint()
      ..color = accentClay.withAlpha(
        (100 + (50 * math.sin(pulseValue * math.pi * 2))).toInt(),
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 + (0.5 * math.sin(pulseValue * math.pi * 2));

    for (final metric in path.computeMetrics()) {
      for (double i = 0; i < metric.length; i += 12) {
        final extract = metric.extractPath(i, i + 6);
        canvas.drawPath(extract, dashPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CaminoRealPainter oldDelegate) =>
      oldDelegate.pulseValue != pulseValue;
}
