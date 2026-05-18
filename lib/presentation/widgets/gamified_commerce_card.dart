// lib/presentation/widgets/gamified_commerce_card.dart
// ─────────────────────────────────────────────────────────────────────────────
// The flagship card for the client lobby. Uses gamification data.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/commerce_tier.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

class GamifiedCommerceCard extends ConsumerStatefulWidget {
  const GamifiedCommerceCard({
    super.key,
    required this.commerce,
    this.distanceInMeters,
    this.onTap,
  });

  final Commerce commerce;
  final double? distanceInMeters;
  final VoidCallback? onTap;

  @override
  ConsumerState<GamifiedCommerceCard> createState() =>
      _GamifiedCommerceCardState();
}

class _GamifiedCommerceCardState extends ConsumerState<GamifiedCommerceCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Color _getTierColor(CommerceTier tier) {
    switch (tier) {
      case CommerceTier.bronze:
        return Colors.brown.shade400;
      case CommerceTier.silver:
        return Colors.blueGrey.shade300;
      case CommerceTier.gold:
        return Colors.amber.shade500;
      case CommerceTier.diamond:
        return Colors.cyanAccent.shade400;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = widget.commerce.userProgress;
    final tier = progress?.currentTier ?? CommerceTier.bronze;
    final stamps = progress?.currentStamps ?? 0;
    
    // Streak active / danger checking logic
    final lastTx = progress?.lastTransactionDate;
    final daysSinceLast = lastTx != null 
        ? DateTime.now().difference(lastTx).inDays 
        : 0;
    final isStreakActive = progress != null && progress.currentStreak > 0 && daysSinceLast <= 7;
    final isStreakInDanger = isStreakActive && daysSinceLast >= 6;

    final programsAsync = ref.watch(activeProgramsProvider);
    final programs = programsAsync.asData?.value ?? [];

    LoyaltyProgram? program;
    for (final p in programs) {
      if (p.commerceId == widget.commerce.id) {
        program = p;
        break;
      }
    }

    final requiredStamps = program?.stampAmount ?? 10;
    final isRewardReady = stamps >= requiredStamps && requiredStamps > 0;

    final tierColor = _getTierColor(tier);



    final displayBanner =
        widget.commerce.bannerUrl ??
        'https://images.unsplash.com/photo-1554118811-1e0d58224f24?auto=format&fit=crop&q=80&w=1200&h=600';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tierColor.withAlpha(80), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
          if (tier == CommerceTier.gold || tier == CommerceTier.diamond)
            BoxShadow(
              color: tierColor.withAlpha(40),
              blurRadius: 15,
              spreadRadius: 2,
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Banner Header ──────────────────────────────────────────────
              Stack(
                children: [
                  Hero(
                    tag: 'banner_${widget.commerce.id}',
                    child: CachedNetworkImage(
                      imageUrl: displayBanner,
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withAlpha(200),
                          ],
                          stops: const [0.4, 1.0],
                        ),
                      ),
                    ),
                  ),
                  // Tier Badge
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [tierColor, tierColor.withAlpha(180)],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            tier == CommerceTier.diamond
                                ? Icons.diamond_rounded
                                : Icons.military_tech_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          const Gap(4),
                          Text(
                            tier.label.toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 10,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Streak 🔥 Badge (top right next to tier badge, or top right corner if donations badge is present)
                  if (isStreakActive)
                    Positioned(
                      top: 12,
                      left: 105, // Right next to the tier badge
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isStreakInDanger
                                ? [Colors.red, Colors.deepOrange]
                                : [Colors.orange, Colors.redAccent],
                          ),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: (isStreakInDanger ? Colors.red : Colors.redAccent).withAlpha(80),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isStreakInDanger
                                  ? Icons.warning_amber_rounded
                                  : Icons.local_fire_department_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                            const Gap(4),
                            Text(
                              isStreakInDanger
                                  ? '¡RACHA EN RIESGO! ⚠️'
                                  : 'RACHA x${progress.currentStreak}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 10,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // Premium Donations badge (top right)
                  if (widget.commerce.acceptsDonations)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(180),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF4CAF50).withAlpha(100),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withAlpha(40),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.volunteer_activism_rounded,
                              color: Color(0xFF81C784),
                              size: 14,
                            ),
                            const Gap(6),
                            Text(
                              'DONANTE',
                              style: TextStyle(
                                color: Colors.green.shade100,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: 12,
                    left: 16,
                    right: 12,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Logo
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(50),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: CachedNetworkImage(
                              imageUrl: widget.commerce.logoUrl ?? '',
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Center(
                                child: Text(
                                  widget.commerce.name.isNotEmpty
                                      ? widget.commerce.name[0].toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                    color: tierColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              errorWidget: (_, __, ___) => Icon(
                                Icons.storefront_rounded,
                                color: tierColor,
                              ),
                            ),
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.commerce.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  shadows: [
                                    const Shadow(
                                      color: Colors.black54,
                                      blurRadius: 4,
                                      offset: Offset(0, 1),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (widget.commerce.shortDescription != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4.0),
                                  child: Text(
                                    widget.commerce.shortDescription!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Colors.white.withAlpha(220),
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              Row(
                                children: [
                                  Icon(
                                    (progress?.hasLiked ?? false) 
                                        ? Icons.favorite_rounded 
                                        : Icons.favorite_border_rounded,
                                    color: (progress?.hasLiked ?? false) 
                                        ? Colors.redAccent 
                                        : Colors.white70,
                                    size: 14,
                                  ),
                                  const Gap(4),
                                  Text(
                                    '${widget.commerce.likesCount}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const Gap(12),
                                  const Icon(
                                    Icons.redeem_rounded,
                                    color: Colors.white70,
                                    size: 14,
                                  ),
                                  const Gap(4),
                                  Text(
                                    '${widget.commerce.totalRedemptions}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Gap(8),
                        isRewardReady
                            ? _RewardReadyBadge(
                                pulseAnim: _pulseAnim,
                                tierColor: tierColor,
                              )
                            : _ProgressBadge(
                                stamps: stamps,
                                requiredStamps: requiredStamps,
                                tierColor: tierColor,
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ], // End of outermost Card stack children
          ),
        ),
      ),
    );
  }
}

// ── Reward Ready Badge (animated shimmer/pulse) ────────────────────────────────
class _RewardReadyBadge extends StatelessWidget {
  const _RewardReadyBadge({required this.pulseAnim, required this.tierColor});
  final Animation<double> pulseAnim;
  final Color tierColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseAnim,
      builder: (_, __) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(160),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Color.lerp(
              const Color(0xFFFFD700),
              Colors.white,
              pulseAnim.value,
            )!.withAlpha((pulseAnim.value * 210).toInt()),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(
                0xFFFFD700,
              ).withAlpha((pulseAnim.value * 140).toInt()),
              blurRadius: 14 * pulseAnim.value,
              spreadRadius: 2 * pulseAnim.value,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Shimmer icon
            ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: const [
                  Color(0xFFFFD700),
                  Colors.white,
                  Color(0xFFFFD700),
                ],
                stops: [0.0, pulseAnim.value, 1.0],
              ).createShader(bounds),
              child: const Icon(
                Icons.card_giftcard_rounded,
                color: Colors.white,
                size: 15,
              ),
            ),
            const Gap(6),
            ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: const [Color(0xFFFFD700), Colors.white],
                stops: [0.0, pulseAnim.value],
              ).createShader(bounds),
              child: const Text(
                '¡Listo para canjear!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Normal Progress Badge ─────────────────────────────────────────────────────
class _ProgressBadge extends StatelessWidget {
  const _ProgressBadge({
    required this.stamps,
    required this.requiredStamps,
    required this.tierColor,
  });
  final int stamps;
  final int requiredStamps;
  final Color tierColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(150),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(30), width: 1),
        boxShadow: [
          BoxShadow(
            color: tierColor.withAlpha(40),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 60,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(20),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                height: 6,
                width: 60 * (stamps / requiredStamps).clamp(0.0, 1.0),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [tierColor, tierColor.withAlpha(180)],
                  ),
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: [
                    BoxShadow(
                      color: tierColor.withAlpha(100),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Gap(8),
          Text(
            '$stamps/$requiredStamps',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
          const Gap(4),
          Icon(Icons.star_rounded, size: 14, color: tierColor),
        ],
      ),
    );
  }
}
