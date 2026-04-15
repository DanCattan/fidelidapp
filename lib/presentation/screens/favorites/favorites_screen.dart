// lib/presentation/screens/favorites/favorites_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Favorites — Airbnb-wishlist × Duolingo-gamification × Starbucks-rewards.
// 2-column card grid, arc progress, inline filter row, spring heart.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:math' as math;
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/commerce_tier.dart';
import 'package:fidelidapp/domain/use_cases/client/toggle_commerce_like_use_case.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/gamification/gamification_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

// ─── Palette per position (cycles) ────────────────────────────────────────────
const _palettes = [
  [Color(0xFF667EEA), Color(0xFF764BA2)],
  [Color(0xFFF093FB), Color(0xFFF5576C)],
  [Color(0xFF4FACFE), Color(0xFF00F2FE)],
  [Color(0xFF43E97B), Color(0xFF38F9D7)],
  [Color(0xFFFA709A), Color(0xFFFEE140)],
  [Color(0xFFFC466B), Color(0xFF3F5EFB)],
  [Color(0xFF0BA360), Color(0xFF3CBA92)],
  [Color(0xFFFFB347), Color(0xFFFFCC33)],
];

/// Favorite commerces screen for client users.
class FavoritesScreen extends ConsumerStatefulWidget {
  /// Creates [FavoritesScreen].
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen>
    with SingleTickerProviderStateMixin {
  _SortMode _sort = _SortMode.recent;
  final Map<String, bool> _optimistic = {};
  late AnimationController _headerCtrl;
  late Animation<double> _headerAnim;

  @override
  void initState() {
    super.initState();
    _headerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _headerAnim = CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _headerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final lobbyAsync = ref.watch(gamifiedLobbyCommercesProvider);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: lobbyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (commerces) {
          // Match each commerce to its loyalty program for stamp thresholds
          final programs =
              ref.watch(activeProgramsProvider).asData?.value ?? [];
          int stampAmountFor(String commerceId) {
            for (final p in programs) {
              if (p.commerceId == commerceId) return p.stampAmount;
            }
            return 10; // sensible default
          }

          final liked = commerces.where((c) {
            final opt = _optimistic[c.id];
            return opt ?? (c.userProgress?.hasLiked ?? false);
          }).toList();

          _applySortInPlace(liked);

          return CustomScrollView(
            slivers: [
              // ── SliverAppBar ─────────────────────────────────────────────
              SliverAppBar(
                floating: true,
                snap: true,
                backgroundColor: colorScheme.surface,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                title: FadeTransition(
                  opacity: _headerAnim,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Favoritos',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                        ),
                      ),
                      if (liked.isNotEmpty)
                        Text(
                          '${liked.length} ${liked.length == 1 ? "comercio guardado" : "comercios guardados"}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.outline,
                          ),
                        ),
                    ],
                  ),
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(48),
                  child: _SortBar(
                    current: _sort,
                    onChanged: (m) => setState(() => _sort = m),
                  ),
                ),
              ),

              // ── Content ───────────────────────────────────────────────────
              liked.isEmpty
                  ? SliverFillRemaining(
                      child: _EmptyFavorites(
                        onExplore: () =>
                            StatefulNavigationShell.of(context).goBranch(0),
                      ),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.78,
                            ),
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => _FavCard(
                            commerce: liked[i],
                            paletteIndex: i % _palettes.length,
                            isLiked:
                                _optimistic[liked[i].id] ??
                                (liked[i].userProgress?.hasLiked ?? true),
                            isRewardReady:
                                (liked[i].userProgress?.currentStamps ?? 0) >=
                                stampAmountFor(liked[i].id),
                            onToggle: () => _toggleLike(liked[i]),
                            onTap: () => context.push(
                              AppRoutes.commerceDetail,
                              extra: liked[i],
                            ),
                          ),
                          childCount: liked.length,
                        ),
                      ),
                    ),
            ],
          );
        },
      ),
    );
  }

  void _applySortInPlace(List<Commerce> list) {
    switch (_sort) {
      case _SortMode.name:
        list.sort((a, b) => a.name.compareTo(b.name));
      case _SortMode.stamps:
        list.sort((a, b) {
          final sa = a.userProgress?.currentStamps ?? 0;
          final sb = b.userProgress?.currentStamps ?? 0;
          return sb.compareTo(sa);
        });
      case _SortMode.tier:
        list.sort((a, b) {
          final ta = CommerceTier.values.indexOf(
            a.userProgress?.currentTier ?? CommerceTier.bronze,
          );
          final tb = CommerceTier.values.indexOf(
            b.userProgress?.currentTier ?? CommerceTier.bronze,
          );
          return tb.compareTo(ta);
        });
      case _SortMode.recent:
        break;
    }
  }

  Future<void> _toggleLike(Commerce commerce) async {
    HapticFeedback.mediumImpact();
    final current =
        _optimistic[commerce.id] ?? (commerce.userProgress?.hasLiked ?? false);
    setState(() => _optimistic[commerce.id] = !current);
    try {
      final user = ref.read(authProvider).value;
      if (user == null) return;
      final uc = getIt<ToggleCommerceLikeUseCase>();
      await uc(
        ToggleLikeParams(clientId: user.id, commerceId: commerce.id),
      ).run();
      ref.invalidate(gamifiedLobbyCommercesProvider);
    } catch (_) {
      setState(() => _optimistic[commerce.id] = current);
    }
  }
}

// ── Sort bar ──────────────────────────────────────────────────────────────────
class _SortBar extends StatelessWidget {
  const _SortBar({required this.current, required this.onChanged});
  final _SortMode current;
  final ValueChanged<_SortMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: _SortMode.values.map((m) {
          final selected = m == current;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(m),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  m.label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: selected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Fav Card ──────────────────────────────────────────────────────────────────
class _FavCard extends StatefulWidget {
  const _FavCard({
    required this.commerce,
    required this.paletteIndex,
    required this.isLiked,
    required this.isRewardReady,
    required this.onToggle,
    required this.onTap,
  });

  final Commerce commerce;
  final int paletteIndex;
  final bool isLiked;
  final bool isRewardReady;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  State<_FavCard> createState() => _FavCardState();
}

class _FavCardState extends State<_FavCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulse = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    if (widget.isRewardReady) _pulseCtrl.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_FavCard old) {
    super.didUpdateWidget(old);
    if (widget.isRewardReady && !_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat(reverse: true);
    } else if (!widget.isRewardReady && _pulseCtrl.isAnimating) {
      _pulseCtrl.stop();
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = _palettes[widget.paletteIndex];
    final progress = widget.commerce.userProgress;
    final stamps = progress?.currentStamps ?? 0;
    // Assume max 10 for visual (actual uses program data via card)
    const maxStamps = 10;
    final fill = (stamps / maxStamps).clamp(0.0, 1.0);
    final tier = progress?.currentTier;

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: colors[0].withAlpha(30),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Gradient header with initial + heart ─────────────────────
              Expanded(
                flex: 5,
                child: Stack(
                  children: [
                    // Gradient background
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: colors,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                    // Decorative circles
                    Positioned(
                      top: -20,
                      right: -20,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withAlpha(18),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -30,
                      left: -10,
                      child: Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withAlpha(12),
                        ),
                      ),
                    ),
                    // Arc progress ring + Premium Logo
                    Center(
                      child: _ArcProgress(
                        fill: fill,
                        color: Colors.white,
                        size: 78,
                        child: Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withAlpha(40),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(20),
                                blurRadius: 10,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(31),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: CachedNetworkImage(
                                  imageUrl: widget.commerce.logoUrl ?? '',
                                  placeholder: (_, __) => Text(
                                    widget.commerce.name.isNotEmpty
                                        ? widget.commerce.name[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => const Icon(
                                    Icons.storefront_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Heart button
                    Positioned(
                      top: 8,
                      right: 4,
                      child: _SpringHeart(
                        isLiked: widget.isLiked,
                        onTap: widget.onToggle,
                      ),
                    ),
                    // Tier chip bottom-left
                    if (tier != null)
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(50),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            tier.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                    // ── Reward-ready badge ─────────────────────────────────
                    if (widget.isRewardReady)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: AnimatedBuilder(
                          animation: _pulse,
                          builder: (_, __) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withAlpha(120),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(
                                  0xFFFFD700,
                                ).withAlpha((_pulse.value * 220).toInt()),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFFFFD700,
                                  ).withAlpha((_pulse.value * 100).toInt()),
                                  blurRadius: 10 * _pulse.value,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ShaderMask(
                                  shaderCallback: (b) => LinearGradient(
                                    colors: const [
                                      Color(0xFFFFD700),
                                      Colors.white,
                                    ],
                                    stops: [0.0, _pulse.value],
                                  ).createShader(b),
                                  child: const Icon(
                                    Icons.card_giftcard_rounded,
                                    color: Colors.white,
                                    size: 10,
                                  ),
                                ),
                                const Gap(3),
                                const Text(
                                  '¡Canjea!',
                                  style: TextStyle(
                                    color: Color(0xFFFFD700),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // ── Info footer ───────────────────────────────────────────────
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.commerce.name,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Gap(2),
                      Text(
                        widget.commerce.category,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.outline,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Gap(6),
                      // Stamp dots
                      _StampDots(stamps: stamps, accentColor: colors[0]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Arc progress ring ─────────────────────────────────────────────────────────
class _ArcProgress extends StatelessWidget {
  const _ArcProgress({
    required this.fill,
    required this.color,
    required this.size,
    required this.child,
  });
  final double fill;
  final Color color;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _ArcPainter(fill: fill, color: color),
          ),
          child,
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter({required this.fill, required this.color});
  final double fill;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    final trackPaint = Paint()
      ..color = Colors.white.withAlpha(40)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final arcPaint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const startAngle = -math.pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      2 * math.pi,
      false,
      trackPaint,
    );
    if (fill > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        2 * math.pi * fill,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.fill != fill;
}

// ── Stamp dots ────────────────────────────────────────────────────────────────
class _StampDots extends StatelessWidget {
  const _StampDots({required this.stamps, required this.accentColor});
  final int stamps;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    const total = 5; // display max 5 dots for compactness
    return Row(
      children: List.generate(total, (i) {
        final filled = i < stamps;
        return Padding(
          padding: const EdgeInsets.only(right: 3),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? accentColor : accentColor.withAlpha(35),
            ),
          ),
        );
      }),
    );
  }
}

// ── Spring Heart ──────────────────────────────────────────────────────────────
class _SpringHeart extends StatefulWidget {
  const _SpringHeart({required this.isLiked, required this.onTap});
  final bool isLiked;
  final VoidCallback onTap;

  @override
  State<_SpringHeart> createState() => _SpringHeartState();
}

class _SpringHeartState extends State<_SpringHeart>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.7), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 0.7, end: 1.3), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _tap() {
    _ctrl.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _tap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(
              widget.isLiked
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: widget.isLiked
                  ? Colors.red.shade300
                  : Colors.white.withAlpha(200),
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptyFavorites extends StatefulWidget {
  const _EmptyFavorites({required this.onExplore});
  final VoidCallback onExplore;

  @override
  State<_EmptyFavorites> createState() => _EmptyFavoritesState();
}

class _EmptyFavoritesState extends State<_EmptyFavorites>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
    _fade = CurvedAnimation(parent: _ctrl, curve: const Interval(0, 0.6));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: FadeTransition(
        opacity: _fade,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _scale,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      colorScheme.primaryContainer,
                      colorScheme.secondaryContainer,
                    ],
                  ),
                ),
                child: Icon(
                  Icons.favorite_rounded,
                  size: 38,
                  color: colorScheme.primary,
                ),
              ),
            ),
            const Gap(20),
            Text(
              'Aún no tienes favoritos',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const Gap(6),
            Text(
              'Guarda los comercios que más\nte gustan tocando ❤️',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colorScheme.outline),
            ),
            const Gap(24),
            FilledButton.tonal(
              onPressed: widget.onExplore,
              child: const Text('Explorar comercios'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sort Mode ─────────────────────────────────────────────────────────────────
enum _SortMode {
  recent('Recientes'),
  name('A – Z'),
  stamps('Más sellos'),
  tier('Mayor nivel');

  const _SortMode(this.label);
  final String label;
}
