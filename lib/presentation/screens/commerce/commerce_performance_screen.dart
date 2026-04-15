// lib/presentation/screens/commerce/commerce_performance_screen.dart
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/screens/commerce/ranking_reports_screen.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';

class CommercePerformanceScreen extends ConsumerWidget {
  const CommercePerformanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(commerceMetricsProvider);
    final transactionsAsync = ref.watch(commerceTransactionsProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Premium App Bar ──────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 120,
            floating: true,
            pinned: true,
            elevation: 0,
            backgroundColor: colorScheme.surface.withAlpha(200),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
              centerTitle: false,
              title: Text(
                'Rendimiento',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            actions: [
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RankingReportsScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.analytics_rounded),
                tooltip: 'Análisis Avanzado',
              ),
              const Gap(8),
            ],
          ),

          metricsAsync.when(
            loading: () => const SliverFillRemaining(
              child: Center(child: AppLoadingIndicator()),
            ),
            error: (e, _) =>
                SliverFillRemaining(child: Center(child: Text('Error: $e'))),
            data: (metrics) {
              final transactions = transactionsAsync.asData?.value ?? [];

              if (transactions.isEmpty) {
                return const SliverFillRemaining(
                  child: AppEmptyState(
                    icon: Icons.analytics_outlined,
                    title: 'Sin datos aún',
                    message:
                        'Las métricas aparecerán cuando realices operaciones.',
                  ),
                );
              }

              // Pre-calculate last 7 days for the chart
              final now = DateTime.now();
              final last7Days = List.generate(
                7,
                (i) => now.subtract(Duration(days: 6 - i)),
              );

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // ── Key Metrics Grid ─────────────────────────────────────
                    _buildMetricsGrid(
                      context,
                      metrics.totalEarned,
                      metrics.totalRedeemed,
                    ),
                    const Gap(24),

                    // ── Activity Graph Card ──────────────────────────────────
                    _buildChartCard(
                      context,
                      title: 'Actividad Semanal',
                      subtitle: 'Visitas y transacciones totales',
                      chart: _ActivityLineChart(
                        last7Days: last7Days,
                        dailyActivity: metrics.dailyTransactions,
                      ),
                    ),
                    const Gap(24),

                    // ── Rewards Pie Card ─────────────────────────────────────
                    if (metrics.rewardPopularity.isNotEmpty) ...[
                      _buildChartCard(
                        context,
                        title: 'Distribución de Canjes',
                        subtitle: 'Por tipo de recompensa',
                        chart: _RewardsPieChart(
                          popularity: metrics.rewardPopularity,
                        ),
                      ),
                      const Gap(24),
                    ],

                    // ── Recent Activity ────────────────────────────────────
                    _buildSummaryCard(context, transactions),
                  ]),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(BuildContext context, int earned, int redeemed) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _MetricCard(
          label: 'Total Puntos',
          value: earned.toString(),
          icon: Icons.stars_rounded,
          color: Colors.orange,
        ),
        _MetricCard(
          label: 'Canjes Realizados',
          value: redeemed.toString(),
          icon: Icons.redeem_rounded,
          color: Colors.green,
        ),
      ],
    );
  }

  Widget _buildChartCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Widget chart,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withAlpha(80),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withAlpha(10),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const Gap(24),
          SizedBox(height: 180, child: chart),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, List transactions) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withAlpha(50),
        ),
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
                    'Historial Reciente',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  TextButton(onPressed: () {}, child: const Text('Ver todo')),
                ],
              ),
            ),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: transactions.length > 5 ? 5 : transactions.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: theme.colorScheme.outlineVariant.withAlpha(50),
              ),
              itemBuilder: (context, index) {
                final tx = transactions[index];
                final isEarn = tx.type == TransactionType.earn;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: (isEarn ? Colors.orange : Colors.green)
                        .withAlpha(30),
                    child: Icon(
                      isEarn ? Icons.add_rounded : Icons.card_giftcard_rounded,
                      color: isEarn ? Colors.orange : Colors.green,
                      size: 18,
                    ),
                  ),
                  title: Text(
                    tx.description.isNotEmpty
                        ? tx.description
                        : (isEarn ? 'Puntos otorgados' : 'Canje'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    DateFormat('dd MMM, hh:mm a').format(tx.timestamp),
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  trailing: Text(
                    '${isEarn ? '+' : '-'}${tx.points}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isEarn ? Colors.orange : Colors.green,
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

class _MetricCard extends StatelessWidget {

  const _MetricCard({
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

class _ActivityLineChart extends StatelessWidget {

  const _ActivityLineChart({
    required this.last7Days,
    required this.dailyActivity,
  });
  final List<DateTime> last7Days;
  final Map<String, int> dailyActivity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                if (value.toInt() < 0 || value.toInt() >= 7) {
                  return const SizedBox();
                }
                final date = last7Days[value.toInt()];
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    DateFormat('E').format(date).substring(0, 1),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(7, (i) {
              final key = DateFormat('yyyy-MM-dd').format(last7Days[i]);
              return FlSpot(i.toDouble(), (dailyActivity[key] ?? 0).toDouble());
            }),
            isCurved: true,
            color: theme.colorScheme.primary,
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary.withAlpha(60),
                  theme.colorScheme.primary.withAlpha(0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardsPieChart extends StatelessWidget {

  const _RewardsPieChart({required this.popularity});
  final Map<String, int> popularity;

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
    ];
    int colorIndex = 0;

    return PieChart(
      PieChartData(
        sectionsSpace: 4,
        centerSpaceRadius: 40,
        sections: popularity.entries.map((e) {
          final color = colors[colorIndex % colors.length];
          colorIndex++;
          return PieChartSectionData(
            color: color,
            value: e.value.toDouble(),
            title: e.value.toString(),
            radius: 50,
            titleStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          );
        }).toList(),
      ),
    );
  }
}
