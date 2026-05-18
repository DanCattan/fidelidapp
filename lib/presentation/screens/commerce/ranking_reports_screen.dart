import 'dart:io';

import 'package:csv/csv.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:fidelidapp/presentation/widgets/subscription_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class RankingReportsScreen extends ConsumerWidget {
  const RankingReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumProvider);
    final metricsAsync = ref.watch(commerceMetricsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Análisis y Reportes')),
      body: SubscriptionOverlay(
        isPremium: isPremium,
        featureName: 'Análisis y Reportes Avanzados',
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            metricsAsync.when(
              data: (metrics) => Column(
                children: [
                  _buildStatCard(
                    context,
                    'Gemas Otorgadas',
                    metrics.totalEarned.toString(),
                    Icons.star_rounded,
                    'Basado en historial',
                  ),
                  const SizedBox(height: 16),
                  _buildStatCard(
                    context,
                    'Puntos Canjeados',
                    metrics.totalRedeemed.toString(),
                    Icons.card_giftcard_rounded,
                    'Basado en historial',
                  ),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
            const SizedBox(height: 32),
            Text(
              'Top Clientes Recientes',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Consumer(
                builder: (context, ref, _) {
                  final txAsync = ref.watch(commerceTransactionsProvider);
                  return txAsync.when(
                    data: (transactions) {
                      if (transactions.isEmpty) {
                        return const Text('Sin datos aún.');
                      }

                      // Group by client and sum points earned
                      final Map<String, int> clientPoints = {};
                      for (final tx in transactions) {
                        if (tx.type.name == 'earn') {
                          clientPoints[tx.clientId] =
                              (clientPoints[tx.clientId] ?? 0) + tx.points;
                        }
                      }

                      final sortedClients = clientPoints.entries.toList()
                        ..sort((a, b) => b.value.compareTo(a.value));

                      final top3 = sortedClients.take(3).toList();
                      final colors = [
                        Colors.orange,
                        Colors.blueGrey,
                        Colors.brown,
                      ];

                      return Column(
                        children: List.generate(top3.length, (i) {
                          final rank = (i + 1).toString();
                          final name = top3[i]
                              .key; // Assuming clientId until we fetch names
                          final exp = '${top3[i].value} EXP';

                          return Column(
                            children: [
                              _buildRankingRow(
                                context,
                                rank,
                                name,
                                exp,
                                colors[i],
                              ),
                              if (i < top3.length - 1) const Divider(),
                            ],
                          );
                        }),
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Text('Error al cargar ranking: $e'),
                  );
                },
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => _exportToCsv(context, ref, isPremium),
                icon: const Icon(Icons.download_rounded),
                label: const Text('Exportar Datos (CSV)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).primaryColor,
                  side: BorderSide(color: Theme.of(context).primaryColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportToCsv(
    BuildContext context,
    WidgetRef ref,
    bool isPremium,
  ) async {
    if (!isPremium) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Esta función es exclusiva para clientes PRO.'),
        ),
      );
      return;
    }

    final metricsAsync = ref.read(commerceMetricsProvider);
    if (metricsAsync.isLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cargando métricas, por favor espera...')),
      );
      return;
    }

    final metrics = metricsAsync.asData?.value;
    if (metrics == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al cargar métricas para exportar.'),
        ),
      );
      return;
    }

    try {
      final List<List<dynamic>> csvData = [
        ['Fecha', 'Métrica', 'Valor'],
        ['Gemas Ofertadas', 'Total', metrics.totalEarned.toString()],
        ['Premios Canjeados', 'Total', metrics.totalRedeemed.toString()],
      ];

      // Insert recent transactions
      final txAsync = ref.read(commerceTransactionsProvider);
      final transactions = txAsync.asData?.value ?? [];

      csvData.add([]);
      csvData.add(['Historial de Transacciones Recientes']);
      csvData.add(['Fecha', 'Cliente ID', 'Puntos', 'Tipo']);

      for (var tx in transactions) {
        csvData.add([
          tx.timestamp.toIso8601String(),
          tx.clientId,
          tx.points.toString(),
          tx.type.name,
        ]);
      }

      final String csv = Csv().encode(csvData);

      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/reporte_rendimiento.csv';
      final file = File(path);
      await file.writeAsString(csv);

      await Share.shareXFiles(
        [XFile(path)],
        text: 'Reporte de Rendimiento exportado.',
      );
    } on Exception catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al exportar: $e')));
      }
    }
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    String subtitle,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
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
              color: Theme.of(context).primaryColor.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Theme.of(context).primaryColor, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: subtitle.startsWith('+') ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankingRow(
    BuildContext context,
    String rank,
    String name,
    String exp,
    Color medalColor,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: medalColor.withAlpha(50),
            radius: 16,
            child: Text(
              rank,
              style: TextStyle(color: medalColor, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              name,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            exp,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
    );
  }
}
