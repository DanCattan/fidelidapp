// lib/presentation/screens/client/client_gifts_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Client-facing screen to view received surprise gifts (pending & expired).
// Accessed from the client's profile/account screen.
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

          final active = gifts.where((g) => !g.isExpired).toList();
          final expired = gifts.where((g) => g.isExpired).toList();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              if (active.isNotEmpty) ...[
                _buildHeader(context, '🎁 Disponibles', active.length),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _GiftCard(gift: active[i]),
                      childCount: active.length,
                    ),
                  ),
                ),
              ],

              if (expired.isNotEmpty) ...[
                _buildHeader(context, 'Expirados', expired.length),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _GiftCard(gift: expired[i], isExpired: true),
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

class _GiftCard extends StatelessWidget {
  const _GiftCard({required this.gift, this.isExpired = false});
  final ReceivedGift gift;
  final bool isExpired;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final now = DateTime.now();
    final daysLeft = gift.expiresAt.difference(now).inDays;
    final isUrgent = !isExpired && daysLeft <= 2;

    final accentColor = isExpired
        ? cs.outline
        : isUrgent
        ? Colors.red
        : cs.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isExpired ? cs.surfaceContainerLowest : cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withAlpha(isExpired ? 30 : 60)),
        boxShadow: isExpired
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accentColor.withAlpha(isExpired ? 15 : 25),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.card_giftcard_rounded,
                color: accentColor,
                size: 22,
              ),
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
                      color: isExpired ? cs.outline : cs.onSurface,
                    ),
                  ),
                  const Gap(6),

                  // Dates
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 12,
                        color: cs.outline,
                      ),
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

                  // Expiry
                  Row(
                    children: [
                      Icon(Icons.timer_outlined, size: 12, color: accentColor),
                      const Gap(4),
                      Text(
                        isExpired
                            ? 'Expiró ${DateFormat("dd/MM/yy").format(gift.expiresAt)}'
                            : isUrgent
                            ? '¡Vence en $daysLeft día${daysLeft == 1 ? '' : 's'}!'
                            : 'Válido hasta ${DateFormat("dd/MM/yy").format(gift.expiresAt)}',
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

            if (!isExpired)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Vigente',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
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
