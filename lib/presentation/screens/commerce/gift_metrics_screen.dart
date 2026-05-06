// lib/presentation/screens/commerce/gift_metrics_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Commerce-facing screen to view gift analytics and recipient tracking.
// Shows general KPIs, per-rule breakdown, and recent activity.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';

// ── Provider ──────────────────────────────────────────────────────────────────
final issuedGiftsProvider =
    StreamProvider.autoDispose<List<IssuedGiftRecord>>((ref) {
  final commerce = ref.watch(currentCommerceProvider);
  if (commerce == null) return const Stream.empty();

  final firestore = getIt<FirebaseFirestore>();
  return firestore
      .collection('commerces')
      .doc(commerce.id)
      .collection('issued_gifts')
      .orderBy('issued_at', descending: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => IssuedGiftRecord.fromJson(d.id, d.data()))
            .toList(),
      );
});

// ── Screen ────────────────────────────────────────────────────────────────────
class GiftMetricsScreen extends ConsumerWidget {
  const GiftMetricsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final giftsAsync = ref.watch(issuedGiftsProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            floating: true,
            pinned: true,
            elevation: 0,
            backgroundColor: cs.surface.withAlpha(200),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
              centerTitle: false,
              title: Text(
                'Métricas de Regalos',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: cs.onSurface,
                ),
              ),
            ),
          ),
          giftsAsync.when(
            loading: () => const SliverFillRemaining(
              child: Center(child: AppLoadingIndicator()),
            ),
            error: (e, _) =>
                SliverFillRemaining(child: Center(child: Text('Error: $e'))),
            data: (gifts) {
              if (gifts.isEmpty) {
                return const SliverFillRemaining(
                  child: AppEmptyState(
                    icon: Icons.analytics_outlined,
                    title: 'Sin datos aún',
                    message:
                        'Las métricas aparecerán cuando se emitan regalos sorpresa.',
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _KpiGrid(gifts: gifts),
                    const Gap(24),
                    _TypeDistributionChart(gifts: gifts),
                    const Gap(24),
                    _PerRuleBreakdown(gifts: gifts),
                    const Gap(24),
                    _RecentActivity(gifts: gifts),
                  ]),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── KPI Grid ──────────────────────────────────────────────────────────────────
class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.gifts});
  final List<IssuedGiftRecord> gifts;

  @override
  Widget build(BuildContext context) {
    final total = gifts.length;
    final redeemed = gifts.where((g) => g.isRedeemed).length;
    final pending = gifts.where((g) => g.status == 'pending').length;
    final rate = total > 0 ? ((redeemed / total) * 100).toStringAsFixed(0) : '0';

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _MetricTile(
          label: 'Total Emitidos',
          value: total.toString(),
          icon: Icons.card_giftcard_rounded,
          color: Colors.blue,
        ),
        _MetricTile(
          label: 'Tasa de Canje',
          value: '$rate%',
          icon: Icons.percent_rounded,
          color: Colors.green,
        ),
        _MetricTile(
          label: 'Pendientes',
          value: pending.toString(),
          icon: Icons.hourglass_bottom_rounded,
          color: Colors.orange,
        ),
        _MetricTile(
          label: 'Canjeados',
          value: redeemed.toString(),
          icon: Icons.check_circle_outline_rounded,
          color: Colors.teal,
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withAlpha(15),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const Gap(8),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Gap(8),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Type Distribution Chart ──────────────────────────────────────────────────
class _TypeDistributionChart extends StatelessWidget {
  const _TypeDistributionChart({required this.gifts});
  final List<IssuedGiftRecord> gifts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final bonusCount =
        gifts.where((g) => g.rewardType == 'bonusStamps').length;
    final itemCount =
        gifts.where((g) => g.rewardType != 'bonusStamps').length;

    if (bonusCount == 0 && itemCount == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: cs.outlineVariant.withAlpha(80)),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withAlpha(10),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Distribución por Tipo',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'Sellos extra vs Productos canjeables',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
          const Gap(24),
          SizedBox(
            height: 180,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 4,
                      centerSpaceRadius: 40,
                      sections: [
                        if (bonusCount > 0)
                          PieChartSectionData(
                            color: Colors.orange,
                            value: bonusCount.toDouble(),
                            title: bonusCount.toString(),
                            radius: 50,
                            titleStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        if (itemCount > 0)
                          PieChartSectionData(
                            color: cs.primary,
                            value: itemCount.toDouble(),
                            title: itemCount.toString(),
                            radius: 50,
                            titleStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const Gap(16),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _LegendItem(color: Colors.orange, label: 'Sellos Extra'),
                    const Gap(8),
                    _LegendItem(color: cs.primary, label: 'Productos'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const Gap(8),
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

// ── Per-Rule Breakdown ───────────────────────────────────────────────────────
class _PerRuleBreakdown extends StatelessWidget {
  const _PerRuleBreakdown({required this.gifts});
  final List<IssuedGiftRecord> gifts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    // Group by giftRuleId
    final grouped = <String, List<IssuedGiftRecord>>{};
    for (final g in gifts) {
      final key = g.giftRuleId.isNotEmpty ? g.giftRuleId : 'unknown';
      grouped.putIfAbsent(key, () => []).add(g);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Por Regla Configurada',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const Gap(12),
        ...grouped.entries.map((entry) {
          final ruleGifts = entry.value;
          final sample = ruleGifts.first;
          final totalRule = ruleGifts.length;
          final redeemedRule = ruleGifts.where((g) => g.isRedeemed).length;
          final isBonusType = sample.rewardType == 'bonusStamps';
          final rateRule = totalRule > 0
              ? ((redeemedRule / totalRule) * 100).toStringAsFixed(0)
              : '0';

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cs.outlineVariant.withAlpha(60)),
              boxShadow: [
                BoxShadow(
                  color: cs.shadow.withAlpha(8),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sample.giftName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isBonusType
                            ? Colors.orange.withAlpha(20)
                            : cs.primaryContainer.withAlpha(50),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isBonusType ? 'Sellos Extra' : 'Producto',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                          color: isBonusType
                              ? Colors.orange.shade700
                              : cs.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const Gap(4),

                // Trigger label
                Row(
                  children: [
                    Icon(Icons.bolt_rounded, size: 12, color: cs.primary),
                    const Gap(4),
                    Text(
                      _triggerLabel(sample.triggerType),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const Gap(12),

                // Stats row
                Row(
                  children: [
                    _StatChip(
                      label: 'Emitidos',
                      value: totalRule.toString(),
                      color: Colors.blue,
                    ),
                    const Gap(8),
                    _StatChip(
                      label: isBonusType ? 'Aplicados' : 'Canjeados',
                      value: redeemedRule.toString(),
                      color: Colors.green,
                    ),
                    const Gap(8),
                    _StatChip(
                      label: 'Tasa',
                      value: '$rateRule%',
                      color: Colors.teal,
                    ),
                  ],
                ),
                const Gap(12),

                // "Ver destinatarios" button
                InkWell(
                  onTap: () => _showRecipients(context, ruleGifts, sample.giftName),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people_outline_rounded,
                            size: 16, color: cs.primary),
                        const Gap(6),
                        Text(
                          'Ver destinatarios',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: cs.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Gap(4),
                        Icon(Icons.arrow_forward_ios_rounded,
                            size: 12, color: cs.primary),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  String _triggerLabel(String trigger) {
    return switch (trigger) {
      'nextStamp' => 'Próximo sello',
      'everyNVisits' => 'Cada N visitas',
      'tierUpgrade' => 'Al subir de nivel',
      'stampCardComplete' => 'Al completar tarjeta',
      'birthdayWeek' => 'Semana de cumpleaños',
      'firstVisitEver' => 'Primera visita',
      'limitedTime' => 'Tiempo limitado',
      _ => trigger,
    };
  }

  void _showRecipients(
    BuildContext context,
    List<IssuedGiftRecord> ruleGifts,
    String giftName,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              // Handle
              const Gap(12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Gap(16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Icon(Icons.people_outline_rounded, size: 20),
                    const Gap(8),
                    Expanded(
                      child: Text(
                        'Destinatarios: $giftName',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${ruleGifts.length}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(12),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.all(20),
                  itemCount: ruleGifts.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final g = ruleGifts[i];
                    final statusColor =
                        g.isRedeemed ? Colors.green : Colors.orange;
                    final statusLabel = g.isRedeemed ? 'Canjeado' : 'Pendiente';

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: statusColor.withAlpha(25),
                        child: Icon(
                          Icons.person_outline_rounded,
                          color: statusColor,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        g.clientName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        DateFormat('dd/MM/yy, HH:mm').format(g.issuedAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withAlpha(20),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color.withAlpha(180),
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Recent Activity ──────────────────────────────────────────────────────────
class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.gifts});
  final List<IssuedGiftRecord> gifts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final recent = gifts.take(10).toList();

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: cs.outlineVariant.withAlpha(50)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  const Icon(Icons.history_toggle_off_rounded, size: 20),
                  const Gap(12),
                  const Text(
                    'Actividad Reciente',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    '${gifts.length} total',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.outline,
                    ),
                  ),
                ],
              ),
            ),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recent.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: cs.outlineVariant.withAlpha(50),
              ),
              itemBuilder: (context, index) {
                final g = recent[index];
                final isBonusType = g.rewardType == 'bonusStamps';
                final statusColor =
                    g.isRedeemed ? Colors.green : Colors.orange;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: (isBonusType ? Colors.orange : cs.primary)
                        .withAlpha(25),
                    child: Icon(
                      isBonusType
                          ? Icons.content_copy_rounded
                          : Icons.card_giftcard_rounded,
                      color: isBonusType ? Colors.orange : cs.primary,
                      size: 18,
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          g.clientName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: statusColor.withAlpha(15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          g.isRedeemed ? '✓' : '⏳',
                          style: TextStyle(fontSize: 10, color: statusColor),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    '${g.giftName} · ${DateFormat('dd/MM, HH:mm').format(g.issuedAt)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
