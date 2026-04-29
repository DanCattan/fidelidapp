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
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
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
                      child: AppEmptyState(
                        title: 'Aún no tienes favoritos',
                        message: 'Guarda los comercios que más te gustan tocando el corazón.',
                        icon: Icons.favorite_border_rounded,
                        actionLabel: 'Explorar comercios',
                        onAction: () =>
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
                              childAspectRatio: 0.72,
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
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(20),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Image Header ─────────────────────────────────────────────
              Expanded(
                flex: 6,
                child: Stack(
                  children: [
                    // Banner Image
                    Positioned.fill(
                      child: CachedNetworkImage(
                        imageUrl: widget.commerce.bannerUrl ??
                            'https://images.unsplash.com/photo-1554118811-1e0d58224f24?auto=format&fit=crop&q=80&w=800',
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: colors,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: colors,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Dark overlay for readability
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withAlpha(60),
                              Colors.black.withAlpha(160),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Logo with Glassmorphism
                    Center(
                      child: _ArcProgress(
                        fill: fill,
                        color: Colors.white,
                        size: 84,
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withAlpha(50),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(40),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(34),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                              child: Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: CachedNetworkImage(
                                    imageUrl: widget.commerce.logoUrl ?? '',
                                    placeholder: (_, __) => Center(
                                      child: Text(
                                        widget.commerce.name.isNotEmpty
                                            ? widget.commerce.name[0]
                                                .toUpperCase()
                                            : '?',
                                        style: TextStyle(
                                          color: colors[0],
                                          fontSize: 24,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    errorWidget: (_, __, ___) => Icon(
                                      Icons.storefront_rounded,
                                      color: colors[0],
                                      size: 28,
                                    ),
                                    fit: BoxFit.cover,
                                  ),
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
                      right: 8,
                      child: _SpringHeart(
                        isLiked: widget.isLiked,
                        onTap: widget.onToggle,
                      ),
                    ),
                    // Tier chip
                    if (tier != null)
                      Positioned(
                        bottom: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(220),
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(30),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Text(
                            tier.label.toUpperCase(),
                            style: TextStyle(
                              color: colors[0],
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    // Reward-ready badge
                    if (widget.isRewardReady)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: AnimatedBuilder(
                          animation: _pulse,
                          builder: (_, __) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD700),
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFFD700).withAlpha(
                                      (100 * _pulse.value).toInt()),
                                  blurRadius: 8 * _pulse.value,
                                  spreadRadius: 2 * _pulse.value,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.stars_rounded,
                                  color: Colors.black,
                                  size: 12,
                                ),
                                const Gap(4),
                                const Text(
                                  '¡CANJEA!',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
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
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.commerce.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Gap(2),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 10,
                            color: colorScheme.outline,
                          ),
                          const Gap(3),
                          Expanded(
                            child: Text(
                              widget.commerce.city ?? 'Local',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.outline,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const Gap(8),
                      // Stamp progress indicator
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: fill,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: colors),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Gap(8),
                          Text(
                            '$stamps/$maxStamps',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                              color: colors[0],
                            ),
                          ),
                        ],
                      ),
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



// ── Sort Mode ─────────────────────────────────────────────────────────────────
enum _SortMode {
  recent('Recientes'),
  name('A – Z'),
  stamps('Más sellos'),
  tier('Mayor nivel');

  const _SortMode(this.label);
  final String label;
}
