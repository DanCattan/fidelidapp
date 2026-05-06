// lib/presentation/screens/client/client_gifts_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Client-facing screen to view received surprise gifts (pending, redeemed & expired).
// Accessed from the client's profile/account screen.
// V2: Supports bonus_stamps and redeemable_item types with canje button.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

// ── Provider ──────────────────────────────────────────────────────────────────
final clientGiftsProvider = StreamProvider.autoDispose<List<ReceivedGift>>((
  ref,
) {
  final auth = ref.watch(authProvider).asData?.value;
  if (auth == null) return const Stream.empty();

  final firestore = getIt<FirebaseFirestore>();
  return firestore
      .collection('clients')
      .doc(auth.id)
      .collection('gifts')
      .orderBy('received_at', descending: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => ReceivedGift.fromJson(d.id, d.data()))
            .toList(),
      );
});

/// Provider to get gifts filtered by a specific commerceId
final clientGiftsForCommerceProvider =
    Provider.autoDispose.family<List<ReceivedGift>, String>((ref, commerceId) {
  final allGifts = ref.watch(clientGiftsProvider).asData?.value ?? [];
  return allGifts.where((g) => g.commerceId == commerceId).toList();
});

// ── Screen ────────────────────────────────────────────────────────────────────
class ClientGiftsScreen extends ConsumerWidget {
  const ClientGiftsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final giftsAsync = ref.watch(clientGiftsProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: const Text('Mis Regalos'),
        centerTitle: false,
        backgroundColor: cs.surface,
        elevation: 0,
      ),
      body: giftsAsync.when(
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (gifts) {
          if (gifts.isEmpty) {
            return const AppEmptyState(
              icon: Icons.card_giftcard_rounded,
              title: 'Aún no tienes regalos',
              message:
                  'Los regalos sorpresa de los comercios que frecuentas aparecerán aquí.',
            );
          }

          final now = DateTime.now();

          // Available: pending + not expired redeemable items
          final available = gifts.where((g) =>
              g.status == 'pending' && now.isBefore(g.expiresAt)).toList();

          // Redeemed: bonus stamps auto-redeemed + manually redeemed items
          final redeemed = gifts.where((g) => g.status == 'redeemed').toList();

          // Expired: pending but past expiry date
          final expired = gifts.where((g) =>
              g.status == 'pending' && now.isAfter(g.expiresAt)).toList();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              if (available.isNotEmpty) ...[
                _buildHeader(context, '🎁 Disponibles', available.length),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _GiftCard(gift: available[i]),
                      childCount: available.length,
                    ),
                  ),
                ),
              ],

              if (redeemed.isNotEmpty) ...[
                _buildHeader(context, '✓ Canjeados', redeemed.length),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _GiftCard(
                        gift: redeemed[i],
                        cardState: _CardState.redeemed,
                      ),
                      childCount: redeemed.length,
                    ),
                  ),
                ),
              ],

              if (expired.isNotEmpty) ...[
                _buildHeader(context, '⏰ Expirados', expired.length),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _GiftCard(
                        gift: expired[i],
                        cardState: _CardState.expired,
                      ),
                      childCount: expired.length,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String label, int count) {
    final theme = Theme.of(context);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Row(
          children: [
            Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const Gap(8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _CardState { active, redeemed, expired }

class _GiftCard extends ConsumerWidget {
  const _GiftCard({
    required this.gift,
    this.cardState = _CardState.active,
  });
  final ReceivedGift gift;
  final _CardState cardState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final now = DateTime.now();
    final daysLeft = gift.expiresAt.difference(now).inDays;
    final isUrgent = cardState == _CardState.active && daysLeft <= 2;
    final isBonusStamps = gift.rewardType == GiftRewardType.bonusStamps;

    final accentColor = switch (cardState) {
      _CardState.expired => cs.outline,
      _CardState.redeemed => Colors.green,
      _CardState.active when isUrgent => Colors.red,
      _ => cs.primary,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardState == _CardState.expired
            ? cs.surfaceContainerLowest
            : cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: accentColor.withAlpha(cardState == _CardState.expired ? 30 : 60)),
        boxShadow: cardState == _CardState.expired
            ? null
            : [
                BoxShadow(
                  color: accentColor.withAlpha(15),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Commerce Logo or Icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accentColor.withAlpha(
                        cardState == _CardState.expired ? 15 : 25),
                    shape: BoxShape.circle,
                    image: gift.commerceLogoUrl != null
                        ? DecorationImage(
                            image: NetworkImage(gift.commerceLogoUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: gift.commerceLogoUrl == null
                      ? Icon(
                          isBonusStamps
                              ? Icons.content_copy_rounded
                              : Icons.card_giftcard_rounded,
                          color: accentColor,
                          size: 22,
                        )
                      : null,
                ),
                const Gap(14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Commerce name
                      Text(
                        gift.commerceName,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Gap(2),
                      // Gift name
                      Text(
                        gift.giftName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: cardState == _CardState.expired
                              ? cs.outline
                              : cs.onSurface,
                        ),
                      ),
                      const Gap(6),

                      // Reward type badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isBonusStamps
                              ? Colors.orange.withAlpha(20)
                              : cs.primaryContainer.withAlpha(50),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isBonusStamps
                              ? '🎯 ${gift.bonusStampsAwarded ?? 2} sellos extra'
                              : '🎁 Producto canjeable',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                            color: isBonusStamps
                                ? Colors.orange.shade700
                                : cs.primary,
                          ),
                        ),
                      ),
                      const Gap(6),

                      // Dates
                      Row(
                        children: [
                          Icon(Icons.calendar_today_outlined,
                              size: 12, color: cs.outline),
                          const Gap(4),
                          Text(
                            'Recibido ${_relativeDate(gift.receivedAt)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.outline,
                            ),
                          ),
                        ],
                      ),
                      const Gap(4),

                      // Expiry / Redeemed
                      Row(
                        children: [
                          Icon(Icons.timer_outlined,
                              size: 12, color: accentColor),
                          const Gap(4),
                          Text(
                            _statusLabel(daysLeft),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: accentColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Status badge
                _buildStatusBadge(cs, accentColor),
              ],
            ),

            // Redeem button for active redeemable items
            if (cardState == _CardState.active && !isBonusStamps) ...[
              const Gap(12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _showRedeemQr(context, ref),
                  icon: const Icon(Icons.qr_code_rounded, size: 18),
                  label: const Text('Canjear'),
                  style: FilledButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(ColorScheme cs, Color accentColor) {
    final (label, bgAlpha) = switch (cardState) {
      _CardState.redeemed => ('Canjeado', 20),
      _CardState.expired => ('Expirado', 15),
      _CardState.active => ('Vigente', 20),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accentColor.withAlpha(bgAlpha),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: accentColor,
        ),
      ),
    );
  }

  String _statusLabel(int daysLeft) {
    return switch (cardState) {
      _CardState.redeemed =>
        'Canjeado ${gift.redeemedAt != null ? DateFormat("dd/MM/yy").format(gift.redeemedAt!) : ""}',
      _CardState.expired =>
        'Expiró ${DateFormat("dd/MM/yy").format(gift.expiresAt)}',
      _CardState.active when daysLeft <= 2 =>
        '¡Vence en $daysLeft día${daysLeft == 1 ? '' : 's'}!',
      _ => 'Válido hasta ${DateFormat("dd/MM/yy").format(gift.expiresAt)}',
    };
  }

  void _showRedeemQr(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    // Get the client's auth ID for secure QR payload
    final authUser = ref.read(authProvider).asData?.value;
    final clientId = authUser?.id ?? '';

    // Build the QR payload with gift + client info
    final qrData =
        '{"type":"gift_redeem","gId":"${gift.id}","cId":"${gift.commerceId}","clId":"$clientId"}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(32, 16, 32, 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Gap(20),
            Text(
              'Muestra este QR al comercio',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const Gap(4),
            Text(
              gift.giftName,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Gap(20),

            // QR Code
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: cs.shadow.withAlpha(15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: QrImageView(
                data: qrData,
                version: QrVersions.auto,
                size: 220,
                gapless: true,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.black87,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.black87,
                ),
              ),
            ),
            const Gap(16),

            Text(
              'En ${gift.commerceName}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.outline,
              ),
            ),
            const Gap(8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.withAlpha(60)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 14, color: Colors.amber),
                  const Gap(6),
                  Text(
                    'Solo válido en el establecimiento',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.amber.shade800,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _relativeDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays == 0) return 'hoy';
    if (diff.inDays == 1) return 'ayer';
    if (diff.inDays < 7) return 'hace ${diff.inDays} días';
    return DateFormat('dd/MM/yy').format(date);
  }
}
