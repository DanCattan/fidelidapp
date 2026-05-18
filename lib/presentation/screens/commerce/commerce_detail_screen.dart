// lib/presentation/screens/commerce/commerce_detail_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/commerce_tier.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';
import 'package:fidelidapp/domain/use_cases/client/toggle_commerce_like_use_case.dart';
import 'package:fidelidapp/presentation/screens/commerce/commerce_map_screen.dart';
import 'package:fidelidapp/presentation/screens/commerce/pdf_viewer_screen.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/client/client_gifts_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/gamification/gamification_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:fidelidapp/presentation/widgets/commerce/animated_stamp_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

class CommerceDetailScreen extends ConsumerStatefulWidget {
  const CommerceDetailScreen({super.key, required this.commerce});

  final Commerce commerce;

  @override
  ConsumerState<CommerceDetailScreen> createState() =>
      _CommerceDetailScreenState();
}

class _CommerceDetailScreenState extends ConsumerState<CommerceDetailScreen> {
  final GlobalKey _rewardsKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  int _historyLimit = 10;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final commerce = widget.commerce;

    // Watch the combined commerce + progress stream for real-time reactivity
    final gamifiedAsync = ref.watch(
      singleGamifiedCommerceProvider(commerce.id),
    );

    final upToDateCommerce = gamifiedAsync.value ?? commerce;

    // Watch the programs for this specific commerce
    final programsAsync = ref.watch(activeProgramsProvider);
    final programs = programsAsync.asData?.value ?? [];

    LoyaltyProgram? activeProgram;
    for (final p in programs) {
      if (p.commerceId == upToDateCommerce.id) {
        activeProgram = p;
        break;
      }
    }

    final displayLogo =
        upToDateCommerce.logoUrl ??
        'https://images.unsplash.com/photo-1583258292688-d5004276d3db?auto=format&fit=crop&q=80&w=200&h=200';

    final currentUserData = ref.watch(authProvider);
    final currentUser = currentUserData.asData?.value;
    final isOwner = upToDateCommerce.ownerId == currentUser?.id;

    return Scaffold(
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverAppBar(
            expandedHeight: 240, // Increased to accommodate the floating card
            pinned: true,
            stretch: true,
            elevation: 0,
            backgroundColor: theme.scaffoldBackgroundColor,
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // 1. Banner Image with Placeholder & Error
                  CachedNetworkImage(
                    imageUrl: upToDateCommerce.bannerUrl ?? '',
                    fit: BoxFit.cover,
                    width: double.infinity,
                    placeholder: (context, url) =>
                        Container(color: Colors.grey.shade100),
                    errorWidget: (context, url, err) => Container(
                      color: Colors.grey.shade200,
                      child: Icon(
                        Icons.image_not_supported_rounded,
                        color: Colors.grey.shade400,
                        size: 48,
                      ),
                    ),
                  ),
                  // 2. Multi-stage Gradient for maximum readability
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.4, 0.7, 1.0],
                        colors: [
                          Colors.black.withAlpha(100),
                          Colors.transparent,
                          Colors.black.withAlpha(40),
                          Colors.black.withAlpha(160),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            leading: const BackButton(color: Colors.white),
            actions: [
              Consumer(
                builder: (context, ref, _) {
                  final isFavorite =
                      upToDateCommerce.userProgress?.hasLiked ?? false;

                  return IconButton(
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      final uc = getIt<ToggleCommerceLikeUseCase>();
                      await uc(
                        ToggleLikeParams(
                          clientId: currentUser?.id ?? '',
                          commerceId: upToDateCommerce.id,
                        ),
                      ).run();
                      ref.invalidate(
                        singleGamifiedCommerceProvider(upToDateCommerce.id),
                      );
                    },
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        key: ValueKey<bool>(isFavorite),
                        color: isFavorite ? Colors.redAccent : Colors.white,
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.share_rounded, color: Colors.white),
              ),
            ],
          ),

          // ──── Main Content ────
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const Gap(20),
                _buildPedidosYaCompactCard(
                  context,
                  theme,
                  upToDateCommerce,
                  displayLogo,
                ),
                const Gap(24),
                _buildVisualTierProgress(context, theme, upToDateCommerce),
                const SizedBox(height: 8),
                if (upToDateCommerce.hasPointsSystem ||
                    activeProgram != null) ...[
                  SizedBox(
                    width: double.infinity, // Expansion for more width
                    child: Transform.scale(
                      scale: 1.0, // Restoring scale to allow full width
                      child: AnimatedStampCard(
                        commerce: upToDateCommerce,
                        program: activeProgram,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (upToDateCommerce.userProgress != null || isOwner) ...[
                  const Gap(8),
                ],
                if (activeProgram != null &&
                    activeProgram.rewards.isNotEmpty) ...[
                  Padding(
                    key: _rewardsKey,
                    padding: EdgeInsets.zero,
                    child: _buildPremiumRewardsCatalog(
                      context,
                      theme,
                      activeProgram,
                      ref,
                      upToDateCommerce,
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
                _buildSurpriseGiftsSection(context, theme, upToDateCommerce),
                const Gap(32),
                _buildActivityHistory(context, theme, upToDateCommerce),
                const SizedBox(height: 50),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSurpriseGiftsSection(
    BuildContext context,
    ThemeData theme,
    Commerce commerce,
  ) {
    return Consumer(
      builder: (context, ref, _) {
        final gifts = ref.watch(giftsForCommerceProvider(commerce.id));
        final pendingGifts =
            gifts.where((g) => g.status == ReceivedGiftStatus.pending).toList();

        if (pendingGifts.isEmpty) return const SizedBox.shrink();

        return GestureDetector(
          onTap: () => _showGiftsBottomSheet(context, pendingGifts, commerce),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 24),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0A0A), // Deep black
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF00FFFF).withValues(alpha: 0.3), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4B0082).withValues(alpha: 0.4), // Arise purple glow
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A0033),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF00FFFF).withValues(alpha: 0.5)),
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    color: Color(0xFF00FFFF), // Neon cyan
                    size: 20,
                  ),
                ),
                const Gap(16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'RECOMPENSAS OCULTAS',
                        style: TextStyle(
                          color: Color(0xFF00FFFF),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const Gap(2),
                      Text(
                        'Tienes ${pendingGifts.length} regalo${pendingGifts.length > 1 ? 's' : ''} listo${pendingGifts.length > 1 ? 's' : ''}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Color(0xFF00FFFF),
                  size: 16,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showGiftsBottomSheet(BuildContext context, List<ReceivedGift> gifts, Commerce commerce) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.only(top: 24, left: 24, right: 24, bottom: 40),
          decoration: const BoxDecoration(
            color: Color(0xFF121212),
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade800,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Gap(24),
              const Text(
                'Tus Recompensas Ocultas',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Gap(8),
              Text(
                'Muestra tu QR en caja para activar estos beneficios.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 14,
                ),
              ),
              const Gap(24),
              ...gifts.map((gift) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF4B0082).withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFF00FFFF), size: 28),
                      const Gap(16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              gift.giftName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const Gap(4),
                            Text(
                              'Válido en este local',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context); // Close sheet
                          context.push('/action?commerceId=${commerce.id}'); // Open unified QR
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4B0082), // Purple
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('ACTIVAR', style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPedidosYaCompactCard(
    BuildContext context,
    ThemeData theme,
    Commerce commerce,
    String displayLogo,
  ) {
    final brandColor = _parseBrandColor(commerce, theme);
    final logoUrl = commerce.logoUrl ?? displayLogo;

    final schedule =
        commerce.openingHours ??
        (commerce.openTime != null && commerce.closeTime != null
            ? '${commerce.openTime} - ${commerce.closeTime}'
            : 'Horario no disponible');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Logo
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade100, width: 1.5),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withAlpha(5), blurRadius: 5),
                  ],
                ),
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: logoUrl,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    errorWidget: (context, url, error) => Icon(
                      Icons.storefront_rounded,
                      color: Colors.grey.shade300,
                      size: 24,
                    ),
                  ),
                ),
              ),
              const Gap(12),
              // Main Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          commerce.category.toUpperCase(),
                          style: TextStyle(
                            color: brandColor.withAlpha(200),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                        if (commerce.rating != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withAlpha(30),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: Colors.amber,
                                  size: 14,
                                ),
                                Text(
                                  ' ${commerce.rating!.toStringAsFixed(1)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11,
                                    color: Colors.amber,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const Gap(2),
                    Text(
                      commerce.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Gap(12),
          // Description
          if (commerce.shortDescription != null ||
              commerce.description != null) ...[
            Text(
              commerce.shortDescription ?? commerce.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.grey.shade600,
                height: 1.4,
                fontSize: 12,
              ),
            ),
            const Gap(12),
          ],
          // Details Grid (Schedule & Address)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  Icons.access_time_rounded,
                  'Horario',
                  schedule,
                  theme,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1, thickness: 0.5),
                ),
                _buildInfoRow(
                  Icons.location_on_rounded,
                  'Dirección',
                  commerce.address ?? 'Dirección no disponible',
                  theme,
                ),
              ],
            ),
          ),
          const Gap(12),
          // Action Icons Row - Redesigned to fit 5 items
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildCircleAction(
                icon: Icons.auto_awesome_rounded,
                color: Colors.deepPurpleAccent,
                onTap: () => _showLoyaltyRoadmap(context, theme, commerce),
                label: 'Nivel',
              ),
              _buildCircleAction(
                icon: Icons.map_rounded,
                color: Colors.blue.shade600,
                onTap: () => _openMap(context, commerce),
                label: 'Mapa',
              ),
              _buildCircleAction(
                icon: Icons.camera_alt_rounded,
                color: const Color(0xFFE1306C),
                onTap: () => _launchURL(
                  context,
                  commerce.instagramUrl ?? '',
                  isInstagram: true,
                ),
                label: 'Insta',
              ),
              _buildCircleAction(
                icon: Icons.language_rounded,
                color: Colors.blue.shade600,
                onTap: () => _launchURL(context, commerce.websiteUrl ?? ''),
                label: 'Web',
              ),
              _buildCircleAction(
                icon: Icons.restaurant_menu_rounded,
                color: brandColor,
                onTap: () {
                  if (commerce.menuUrl != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PdfViewerScreen(
                          url: commerce.menuUrl!,
                          title: 'Carta - ${commerce.name}',
                        ),
                      ),
                    );
                  } else {
                    _showNotAvailable(context, 'Menú no disponible');
                  }
                },
                label: 'Carta',
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openMap(BuildContext context, Commerce commerce) async {
    final hasLocation = commerce.latitude != null && commerce.longitude != null;

    if (hasLocation) {
      // Use internal map
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CommerceMapScreen(
            commerceName: commerce.name,
            latitude: commerce.latitude!,
            longitude: commerce.longitude!,
          ),
        ),
      );
    } else if (commerce.address != null &&
        commerce.address!.trim().isNotEmpty) {
      // Logic for address based search (FIX)
      final encodedAddress = Uri.encodeComponent(commerce.address!.trim());
      final googleMapsUrl = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$encodedAddress',
      );
      final appleMapsUrl = Uri.parse(
        'https://maps.apple.com/?q=$encodedAddress',
      );

      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(appleMapsUrl)) {
        await launchUrl(appleMapsUrl, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          _showNotAvailable(context, 'No se pudo abrir el mapa');
        }
      }
    } else {
      _showNotAvailable(context, 'Ubicación no configurada');
    }
  }

  Future<void> _launchURL(
    BuildContext context,
    String url, {
    bool isInstagram = false,
  }) async {
    String finalUrl = url.trim();
    if (finalUrl.isEmpty) return;

    if (isInstagram &&
        !finalUrl.contains('/') &&
        !finalUrl.startsWith('http')) {
      // It's likely just a handle like 'mybusiness' or '@mybusiness'
      final handle = finalUrl.startsWith('@')
          ? finalUrl.substring(1)
          : finalUrl;
      finalUrl = 'https://instagram.com/$handle';
    } else if (!finalUrl.startsWith('http')) {
      finalUrl = 'https://$finalUrl';
    }

    try {
      final uri = Uri.parse(finalUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw 'No se pudo abrir el enlace';
      }
    } on Exception catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al abrir: $finalUrl'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
    ThemeData theme,
  ) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade400),
        const Gap(8),
        Expanded(
          child: Row(
            children: [
              Text(
                '$label: ',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCircleAction({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    String? label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: color.withAlpha(15),
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(10), // Reduced from 12
              child: Icon(icon, size: 20, color: color), // Reduced from 22
            ),
          ),
        ),
        if (label != null) ...[
          const Gap(4), // Reduced from 6
          Text(
            label,
            style: TextStyle(
              color: color.withAlpha(200),
              fontSize: 9, // Reduced from 10
              fontWeight: FontWeight.w900,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ],
    );
  }


  void _showLoyaltyRoadmap(
    BuildContext context,
    ThemeData theme,
    Commerce commerce,
  ) {
    final progress = commerce.userProgress;
    final currentTier = progress?.currentTier ?? CommerceTier.bronze;
    final gamification = commerce.gamificationSettings;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.9,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: ListView(
            controller: controller,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withAlpha(50),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Gap(24),
              Text(
                'Hoja de Ruta de Lealtad',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const Gap(4),
              Text(
                'Aquí se encuentran los beneficios que ${commerce.name} tiene configurado para cada nivel',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary.withAlpha(200),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Gap(32),

              ...CommerceTier.values.map((tier) {
                final configuredBenefits =
                    gamification.tierBenefits[tier.value];
                final benefitList =
                    configuredBenefits != null &&
                        configuredBenefits.trim().isNotEmpty
                    ? configuredBenefits
                          .trim()
                          .split('\n')
                          .where((s) => s.trim().isNotEmpty)
                          .toList()
                    : tier.getFallbackBenefits();

                final color = switch (tier) {
                  CommerceTier.bronze => Colors.brown.shade400,
                  CommerceTier.silver => Colors.blueGrey.shade300,
                  CommerceTier.gold => Colors.amber.shade600,
                  CommerceTier.diamond => Colors.cyan.shade600,
                };

                final expRequired = switch (tier) {
                  CommerceTier.bronze => 0,
                  CommerceTier.silver => 50,
                  CommerceTier.gold => 150,
                  CommerceTier.diamond => 300,
                };

                return _buildTierGuideItem(
                  context,
                  theme,
                  tier: tier,
                  color: color,
                  expRequired: expRequired,
                  benefits: benefitList,
                  isCurrent: currentTier == tier,
                  isUnlocked: (progress?.totalExp ?? 0) >= expRequired,
                );
              }),

              const Gap(32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: Colors.grey,
                  ),
                  const Gap(6),
                  Text(
                    'Cada 1 Sello sumas ${gamification.rewardPerStamp} EXP',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const Gap(32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTierGuideItem(
    BuildContext context,
    ThemeData theme, {
    required CommerceTier tier,
    required Color color,
    required int expRequired,
    required List<String> benefits,
    bool isCurrent = false,
    bool isUnlocked = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isCurrent ? color.withAlpha(20) : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isCurrent
              ? color
              : (isUnlocked
                    ? color.withAlpha(50)
                    : theme.dividerColor.withAlpha(30)),
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _TierBadge(tier: tier, color: color),
              if (isCurrent)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'NIVEL ACTUAL',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              else if (!isUnlocked)
                Text(
                  '$expRequired EXP neces.',
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const Gap(16),
          ...benefits.map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 14,
                    color: isUnlocked || isCurrent
                        ? color
                        : Colors.grey.shade300,
                  ),
                  const Gap(8),
                  Expanded(
                    child: Text(
                      b,
                      style: TextStyle(
                        fontSize: 12,
                        color: isUnlocked || isCurrent
                            ? Colors.black87
                            : Colors.grey.shade400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisualTierProgress(
    BuildContext context,
    ThemeData theme,
    Commerce commerce,
  ) {
    final progress = commerce.userProgress;
    final currentTier = progress?.currentTier ?? CommerceTier.bronze;
    final exp = progress?.totalExp ?? 0;

    // Tier-specific UI data
    final tierColor = switch (currentTier) {
      CommerceTier.bronze => Colors.brown.shade400,
      CommerceTier.silver => Colors.blueGrey.shade300,
      CommerceTier.gold => Colors.amber.shade600,
      CommerceTier.diamond => Colors.cyan.shade600,
    };

    final nextTier = switch (currentTier) {
      CommerceTier.bronze => CommerceTier.silver,
      CommerceTier.silver => CommerceTier.gold,
      CommerceTier.gold => CommerceTier.diamond,
      CommerceTier.diamond => null,
    };

    final nextExpNeeded = switch (currentTier) {
      CommerceTier.bronze => 50,
      CommerceTier.silver => 150,
      CommerceTier.gold => 300,
      _ => 0,
    };

    final progressPercent = nextTier != null
        ? (exp / nextExpNeeded).clamp(0.0, 1.0)
        : 1.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tu Nivel en ${commerce.name}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              _TierBadge(tier: currentTier, color: tierColor),
            ],
          ),
          const Gap(8),
          // Progress bar container (Simplified and Slimmer)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: tierColor.withAlpha(15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tierColor.withAlpha(25)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      currentTier.label,
                      style: TextStyle(
                        color: tierColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    if (nextTier != null)
                      Text(
                        'Faltan ${nextExpNeeded - exp} EXP',
                        style: TextStyle(
                          color: tierColor.withAlpha(180),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
                const Gap(8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progressPercent,
                    minHeight: 6, // Reduced from 10
                    backgroundColor: theme.dividerColor.withAlpha(20),
                    valueColor: AlwaysStoppedAnimation<Color>(tierColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumRewardsCatalog(
    BuildContext context,
    ThemeData theme,
    LoyaltyProgram program,
    WidgetRef ref,
    Commerce commerce,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recompensas Premium',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              '${program.rewards.length} disponibles',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        const Gap(16),
        ...program.rewards.map((reward) {
          final isLocked =
              (commerce.userProgress?.totalExp ?? 0) < reward.pointsCost;
          final progress =
              (commerce.userProgress?.totalExp ?? 0) / reward.pointsCost;

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: theme.dividerColor.withAlpha(40)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(10),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (isLocked ? Colors.grey : theme.colorScheme.primary)
                        .withAlpha(15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    isLocked
                        ? Icons.lock_outline_rounded
                        : Icons.redeem_rounded,
                    color: isLocked ? Colors.grey : theme.colorScheme.primary,
                    size: 24,
                  ),
                ),
                const Gap(16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reward.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: isLocked
                              ? Colors.grey.shade700
                              : Colors.black87,
                        ),
                      ),
                      const Gap(4),
                      Text(
                        '${reward.pointsCost} EXP',
                        style: TextStyle(
                          color: isLocked
                              ? Colors.grey
                              : theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      if (isLocked && progress > 0.1) ...[
                        const Gap(8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress.clamp(0.0, 1.0),
                            minHeight: 4,
                            backgroundColor: Colors.grey.shade100,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              theme.colorScheme.primary.withAlpha(100),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Gap(16),
                if (!isLocked)
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: theme.colorScheme.primary.withAlpha(150),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildActivityHistory(
    BuildContext context,
    ThemeData theme,
    Commerce commerce,
  ) {
    return Consumer(
      builder: (context, ref, _) {
        final transactionsAsync = ref.watch(
          clientCommerceTransactionsProvider(commerce.id),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Historial de Actividad',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const Gap(16),
            Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: theme.dividerColor.withAlpha(30)),
              ),
              child: transactionsAsync.when(
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Center(
                        child: Text(
                          'No hay actividad reciente aún.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: [
                      ...transactions.take(_historyLimit).map((tx) {
                        final isEarn = tx.points >= 0;
                        return ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: (isEarn ? Colors.green : Colors.orange)
                                  .withAlpha(20),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isEarn
                                  ? Icons.add_circle_outline_rounded
                                  : Icons.redeem_rounded,
                              size: 18,
                              color: isEarn ? Colors.green : Colors.orange,
                            ),
                          ),
                          title: Text(
                            tx.description.isNotEmpty
                                ? tx.description
                                : (isEarn
                                      ? 'Sello obtenido'
                                      : 'Canje realizado'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(
                            '${tx.timestamp.day}/${tx.timestamp.month}/${tx.timestamp.year}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: isEarn
                              ? Text(
                                  '+${tx.points} EXP',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: Colors.green,
                                    fontSize: 12,
                                  ),
                                )
                              : const Icon(
                                  Icons.emoji_events_rounded,
                                  color: Colors.amber,
                                  size: 20,
                                ),
                          dense: true,
                        );
                      }),
                      if (transactions.length > _historyLimit) ...[
                        const Divider(height: 1),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: () =>
                                setState(() => _historyLimit += 10),
                            child: Text(
                              'MOSTRAR 10 MÁS',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Error al cargar historial'),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Color _parseBrandColor(Commerce commerce, ThemeData theme) {
    if (commerce.brandColor != null) {
      try {
        final hex = commerce.brandColor!.replaceFirst('#', '');
        return Color(int.parse('FF$hex', radix: 16));
      } on Exception catch (_, __) {
        return theme.colorScheme.primary;
      }
    }
    return theme.colorScheme.primary;
  }

  void _showNotAvailable(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}

class _TierBadge extends StatelessWidget {
  const _TierBadge({required this.tier, required this.color});
  final CommerceTier tier;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final icon = switch (tier) {
      CommerceTier.bronze => Icons.military_tech_rounded,
      CommerceTier.silver => Icons.military_tech_rounded,
      CommerceTier.gold => Icons.military_tech_rounded,
      CommerceTier.diamond => Icons.diamond_rounded,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(80),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const Gap(4),
          Text(
            tier.label.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 10,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
