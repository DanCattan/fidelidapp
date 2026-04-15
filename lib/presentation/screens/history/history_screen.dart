// lib/presentation/screens/history/history_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Transaction history screen — role-aware, wired to real Firestore providers.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

/// Transaction history screen — shows earn/redeem history for both roles.
class HistoryScreen extends ConsumerStatefulWidget {
  /// Creates [HistoryScreen].
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  TransactionType? _filter; // null = all

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.asData?.value;
    final isCommerce = user?.isCommerce ?? false;

    final txAsync = isCommerce
        ? ref.watch(commerceTransactionsProvider)
        : ref.watch(clientTransactionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: _FilterChips(
            current: _filter,
            onChanged: (t) => setState(() => _filter = t),
          ),
        ),
      ),
      body: txAsync.when(
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (e, _) => Center(child: Text('Error cargando historial: $e')),
        data: (txs) {
          final filtered = _filter == null
              ? txs
              : txs.where((t) => t.type == _filter).toList();

          if (filtered.isEmpty) {
            return const AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Sin movimientos',
              message: 'Tus puntos ganados y canjes aparecerán aquí.',
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              isCommerce
                  ? ref.invalidate(commerceTransactionsProvider)
                  : ref.invalidate(clientTransactionsProvider);
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const Gap(8),
              itemBuilder: (_, i) =>
                  _TransactionTile(tx: filtered[i], showClientId: isCommerce),
            ),
          );
        },
      ),
    );
  }
}

// ── Filter Chips ─────────────────────────────────────────────────────────────
class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.current, required this.onChanged});
  final TransactionType? current;
  final ValueChanged<TransactionType?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _Chip(
            label: 'Todos',
            selected: current == null,
            onTap: () => onChanged(null),
          ),
          const Gap(8),
          _Chip(
            label: 'Ganados',
            icon: Icons.add_circle_outline,
            color: AppColors.success,
            selected: current == TransactionType.earn,
            onTap: () => onChanged(TransactionType.earn),
          ),
          const Gap(8),
          _Chip(
            label: 'Canjeados',
            icon: Icons.redeem_rounded,
            color: AppColors.accent,
            selected: current == TransactionType.redeem,
            onTap: () => onChanged(TransactionType.redeem),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveColor = color ?? colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? effectiveColor.withValues(alpha: 0.15)
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? effectiveColor : colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: selected ? effectiveColor : null),
              const Gap(4),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? effectiveColor : null,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Transaction Tile ──────────────────────────────────────────────────────────
class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.tx, this.showClientId = false});
  final LoyaltyTransaction tx;
  final bool showClientId;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isEarn = tx.type == TransactionType.earn;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          // Icon badge
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isEarn
                  ? AppColors.success.withValues(alpha: 0.12)
                  : AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isEarn ? Icons.add_circle_outline : Icons.redeem_rounded,
              color: isEarn ? AppColors.success : AppColors.accent,
              size: 22,
            ),
          ),
          const Gap(12),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description.isNotEmpty
                      ? tx.description
                      : (isEarn ? 'Puntos ganados' : 'Canje de recompensa'),
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Gap(2),
                if (showClientId)
                  Text(
                    'Cliente: ${tx.clientId.substring(0, 8)}…',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                Text(
                  _formatDate(tx.timestamp),
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
          // Points badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isEarn
                  ? AppColors.success.withValues(alpha: 0.1)
                  : colorScheme.errorContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${isEarn ? '+' : '−'}${tx.points} pts',
              style: textTheme.labelMedium?.copyWith(
                color: isEarn ? AppColors.success : colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return 'Hoy ${_time(dt)}';
    if (diff.inDays == 1) return 'Ayer ${_time(dt)}';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  String _time(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}
