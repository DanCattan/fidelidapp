// lib/presentation/screens/history/advanced_history_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Advanced client transaction history — filterable by type, commerce & date.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/viewmodels/gamification/gamification_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

/// Full-featured history screen for client users.
class AdvancedHistoryScreen extends ConsumerStatefulWidget {
  /// Creates [AdvancedHistoryScreen].
  const AdvancedHistoryScreen({super.key});

  @override
  ConsumerState<AdvancedHistoryScreen> createState() =>
      _AdvancedHistoryScreenState();
}

class _AdvancedHistoryScreenState extends ConsumerState<AdvancedHistoryScreen> {
  TransactionType? _typeFilter;
  String? _selectedCommerceId; // null = all
  _DateRange _dateRange = _DateRange.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final txAsync = ref.watch(clientTransactionsProvider);
    final progressAsync = ref.watch(clientProgressStreamProvider);
    final lobbyAsync = ref.watch(gamifiedLobbyCommercesProvider);

    // Build commerce ID → Commerce lookup for navigation
    final commerceMap = <String, Commerce>{
      for (final c in lobbyAsync.asData?.value ?? []) c.id: c,
    };

    // Build commerce options from user's visited commerces
    final commerceOptions =
        progressAsync.asData?.value.map((p) => p.commerceId).toSet().toList() ??
        [];

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Historial'),
        centerTitle: false,
        titleTextStyle: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
        ),
      ),
      body: txAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (allTxs) {
          final filtered = _applyFilters(allTxs);

          return Column(
            children: [
              // ── Filter Bar ────────────────────────────────────────────────
              _FilterBar(
                typeFilter: _typeFilter,
                commerceFilter: _selectedCommerceId,
                dateRange: _dateRange,
                commerceOptions: commerceOptions,
                onTypeChanged: (t) => setState(() => _typeFilter = t),
                onCommerceChanged: (c) =>
                    setState(() => _selectedCommerceId = c),
                onDateChanged: (d) => setState(() => _dateRange = d),
              ),
              // ── Summary Strip ─────────────────────────────────────────────
              _SummaryStrip(txs: filtered),
              // ── Grouped List ──────────────────────────────────────────────
              Expanded(
                child: filtered.isEmpty
                    ? _EmptyState(hasFilters: _hasActiveFilters)
                    : _GroupedList(
                        txs: filtered,
                        commerceMap: commerceMap,
                        onRefresh: () async =>
                            ref.invalidate(clientTransactionsProvider),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<LoyaltyTransaction> _applyFilters(List<LoyaltyTransaction> txs) {
    var result = txs;
    if (_typeFilter != null) {
      result = result.where((t) => t.type == _typeFilter).toList();
    }
    if (_selectedCommerceId != null) {
      result = result
          .where((t) => t.commerceId == _selectedCommerceId)
          .toList();
    }
    final cutoff = _dateRange.cutoff;
    if (cutoff != null) {
      result = result.where((t) => t.timestamp.isAfter(cutoff)).toList();
    }
    return result;
  }

  bool get _hasActiveFilters =>
      _typeFilter != null ||
      _selectedCommerceId != null ||
      _dateRange != _DateRange.all;
}

// ── Filter Bar ────────────────────────────────────────────────────────────────
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.typeFilter,
    required this.commerceFilter,
    required this.dateRange,
    required this.commerceOptions,
    required this.onTypeChanged,
    required this.onCommerceChanged,
    required this.onDateChanged,
  });

  final TransactionType? typeFilter;
  final String? commerceFilter;
  final _DateRange dateRange;
  final List<String> commerceOptions;
  final ValueChanged<TransactionType?> onTypeChanged;
  final ValueChanged<String?> onCommerceChanged;
  final ValueChanged<_DateRange> onDateChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      color: colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: type filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _Chip(
                  label: 'Todos',
                  selected: typeFilter == null,
                  onTap: () => onTypeChanged(null),
                ),
                const Gap(8),
                _Chip(
                  label: 'Sellos',
                  icon: Icons.stars_rounded,
                  color: const Color(0xFF4CAF50),
                  selected: typeFilter == TransactionType.earn,
                  onTap: () => onTypeChanged(
                    typeFilter == TransactionType.earn
                        ? null
                        : TransactionType.earn,
                  ),
                ),
                const Gap(8),
                _Chip(
                  label: 'Canjes',
                  icon: Icons.redeem_rounded,
                  color: colorScheme.primary,
                  selected: typeFilter == TransactionType.redeem,
                  onTap: () => onTypeChanged(
                    typeFilter == TransactionType.redeem
                        ? null
                        : TransactionType.redeem,
                  ),
                ),
                const Gap(16),
                // Date range picker
                _DateChip(current: dateRange, onChanged: onDateChanged),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Chip ────────────────────────────────────────────────────────────────────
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
    final c = color ?? colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? c.withAlpha(30) : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? c : colorScheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: selected ? c : colorScheme.outline),
              const Gap(4),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? c : colorScheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Date Range Chip ──────────────────────────────────────────────────────────
class _DateChip extends StatelessWidget {
  const _DateChip({required this.current, required this.onChanged});
  final _DateRange current;
  final ValueChanged<_DateRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isActive = current != _DateRange.all;
    return GestureDetector(
      onTap: () => _showPicker(context),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? colorScheme.primary.withAlpha(25)
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? colorScheme.primary : colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 13,
              color: isActive ? colorScheme.primary : colorScheme.outline,
            ),
            const Gap(4),
            Text(
              current.label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: isActive
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
            const Gap(2),
            Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: isActive ? colorScheme.primary : colorScheme.outline,
            ),
          ],
        ),
      ),
    );
  }

  void _showPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rango de fecha',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Gap(16),
                ..._DateRange.values.map(
                  (r) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      current == r
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: current == r
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    title: Text(r.label),
                    onTap: () {
                      onChanged(r);
                      Navigator.of(context).pop();
                    },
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

// ── Summary Strip ─────────────────────────────────────────────────────────────
class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.txs});
  final List<LoyaltyTransaction> txs;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final stamps = txs.where((t) => t.type == TransactionType.earn).length;
    final redeems = txs.where((t) => t.type == TransactionType.redeem).length;
    final totalPts = txs
        .where((t) => t.type == TransactionType.earn)
        .fold(0, (s, t) => s + t.points);
    final commerces = txs.map((t) => t.commerceId).toSet().length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      decoration: const BoxDecoration(color: Colors.transparent),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _SumItem(
            icon: Icons.stars_rounded,
            color: const Color(0xFF4CAF50),
            value: '$stamps',
            label: 'Sellos',
          ),
          _SumItem(
            icon: Icons.redeem_rounded,
            color: colorScheme.primary,
            value: '$redeems',
            label: 'Canjes',
          ),
          _SumItem(
            icon: Icons.toll_rounded,
            color: const Color(0xFFFFB300),
            value: '+$totalPts',
            label: 'Pts',
          ),
          _SumItem(
            icon: Icons.storefront_rounded,
            color: const Color(0xFF9C27B0),
            value: '$commerces',
            label: 'Locales',
          ),
        ],
      ),
    );
  }
}

class _SumItem extends StatelessWidget {
  const _SumItem({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow.withAlpha(150),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color.withAlpha(200), size: 16),
            const Gap(6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
            const Gap(2),
            Text(
              label.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colorScheme.outline.withAlpha(180),
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Grouped List ──────────────────────────────────────────────────────────────
class _GroupedList extends StatelessWidget {
  const _GroupedList({
    required this.txs,
    required this.commerceMap,
    required this.onRefresh,
  });
  final List<LoyaltyTransaction> txs;
  final Map<String, Commerce> commerceMap;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    // Group by date bucket
    final grouped = <String, List<LoyaltyTransaction>>{};
    for (final tx in txs) {
      final key = _bucketLabel(tx.timestamp);
      grouped.putIfAbsent(key, () => []).add(tx);
    }

    final keys = grouped.keys.toList();
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: keys.length,
        itemBuilder: (_, i) {
          final bucket = keys[i];
          final items = grouped[bucket]!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  bucket,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              ...items.map(
                (tx) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _TxTile(tx: tx, commerce: commerceMap[tx.commerceId]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _bucketLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'HOY';
    if (diff == 1) return 'AYER';
    if (diff < 7) return 'ESTA SEMANA';
    if (diff < 30) return 'ESTE MES';
    return '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }
}

// ── Transaction Tile ─────────────────────────────────────────────────────────
class _TxTile extends StatelessWidget {
  const _TxTile({required this.tx, this.commerce});
  final LoyaltyTransaction tx;
  final Commerce? commerce;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final isEarn = tx.type == TransactionType.earn;
    final accentColor = isEarn ? const Color(0xFF4CAF50) : colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Minimalist Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor.withAlpha(20),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isEarn ? Icons.stars_rounded : Icons.redeem_rounded,
              color: accentColor,
              size: 20,
            ),
          ),
          const Gap(16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description.isNotEmpty
                      ? tx.description
                      : (isEarn ? 'Sello ganado' : 'Canje de recompensa'),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Gap(4),
                Row(
                  children: [
                    if (commerce != null)
                      GestureDetector(
                        onTap: () => context.push(
                          AppRoutes.commerceDetail,
                          extra: commerce,
                        ),
                        child: Text(
                          commerce!.name,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary.withAlpha(200),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    else
                      Text(
                        tx.commerceId,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.outline,
                        ),
                      ),
                    const Gap(8),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.outlineVariant,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const Gap(8),
                    Text(
                      _formatDate(tx.timestamp),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.outline.withAlpha(150),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Gap(12),
          // Clean Points badge
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isEarn ? '+' : '−'}${tx.points.abs()}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
              Text(
                isEarn ? 'PTS' : 'SELLOS',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: accentColor.withAlpha(150),
                  fontWeight: FontWeight.w900,
                  fontSize: 8,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inHours < 1) return 'Hace ${diff.inMinutes}m';
    if (diff.inDays == 0) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.day}/${dt.month}';
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasFilters});
  final bool hasFilters;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 60,
            color: colorScheme.outlineVariant,
          ),
          const Gap(16),
          Text(
            hasFilters
                ? 'Sin resultados con estos filtros'
                : 'Sin transacciones aún',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: colorScheme.outline),
          ),
          const Gap(6),
          Text(
            'Acumula sellos y canjea recompensas\npara ver tu historial aquí.',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colorScheme.outlineVariant),
          ),
        ],
      ),
    );
  }
}

// ── Date Range Enum ───────────────────────────────────────────────────────────
enum _DateRange {
  all('Todas las fechas', null),
  today('Hoy', 0),
  week('Últimos 7 días', 7),
  month('Últimos 30 días', 30),
  quarter('Últimos 3 meses', 90);

  const _DateRange(this.label, this._days);
  final String label;
  final int? _days;

  DateTime? get cutoff =>
      _days == null ? null : DateTime.now().subtract(Duration(days: _days));
}
