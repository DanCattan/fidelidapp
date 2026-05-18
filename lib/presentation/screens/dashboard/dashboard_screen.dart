// lib/presentation/screens/dashboard/dashboard_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Role-aware dashboard. Shows Commerce view or Client view based on [AppUser.role].
// Wired to real Firestore data via Riverpod providers.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/env/app_environment.dart';
import 'package:fidelidapp/core/env/env_config.dart';
import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/subscription_status.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/screens/commerce/tier_benefits_config_screen.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifications_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:fidelidapp/presentation/widgets/commerce/loyalty_quick_config_card.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Role-aware home dashboard.
class DashboardScreen extends ConsumerWidget {
  /// Creates [DashboardScreen].
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return authState.when(
      loading: () => const AppFullScreenLoader(),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (user) {
        if (user == null) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => context.go(AppRoutes.login),
          );
          return const AppFullScreenLoader();
        }
        return _CommerceDashboard(userName: user.displayName, userId: user.id);
      },
    );
  }
}

// ── Commerce Dashboard ─────────────────────────────────────────────────────
class _CommerceDashboard extends ConsumerWidget {
  const _CommerceDashboard({required this.userName, required this.userId});
  final String userName;
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final commercesAsync = ref.watch(commercesByOwnerProvider);

    return commercesAsync.when(
      loading: () => const AppFullScreenLoader(),
      error: (error, _) => Scaffold(
        body: AppEmptyState(
          icon: Icons.wifi_off_rounded,
          title: 'Error de Conexión',
          message: 'No pudimos conectar con el servidor. Verifica tu conexión o el estado del emulador.',
          actionLabel: 'Reintentar',
          onAction: () => ref.invalidate(commercesByOwnerProvider),
        ),
      ),
      data: (commerces) {
        if (commerces.isEmpty) {
          return Scaffold(
            body: AppEmptyState(
              icon: Icons.store_rounded,
              title: '¡Bienvenido!',
              message: 'Aún no tienes un comercio registrado. Comienza configurando tu primer local comercial.',
              actionLabel: 'Crear Mi Comercio',
              onAction: () => context.push(AppRoutes.registerCommerce),
            ),
          );
        }

        final commerce = commerces.first;
        final programsAsync = ref.watch(commerceProgramsProvider);
        final txAsync = ref.watch(commerceTransactionsProvider);

        // Compute KPIs from live data
        final programs = programsAsync.asData?.value ?? [];
        final transactions = txAsync.asData?.value ?? [];
        final todayRedeems = transactions
            .where(
              (t) =>
                  t.type == TransactionType.redeem &&
                  t.timestamp.day == DateTime.now().day &&
                  t.timestamp.month == DateTime.now().month,
            )
            .length;

        final activeClients = transactions.map((t) => t.clientId).toSet().length;
        final totalPoints = transactions
            .where((t) => t.type == TransactionType.earn)
            .fold(0, (acc, t) => acc + t.points);

        // Compute graph data (last 7 days)
        final now = DateTime.now();
        final spots = <FlSpot>[];
        double maxCount = 5;
        for (int i = 6; i >= 0; i--) {
          final date = now.subtract(Duration(days: i));
          final count = transactions
              .where(
                (t) =>
                    t.timestamp.year == date.year &&
                    t.timestamp.month == date.month &&
                    t.timestamp.day == date.day,
              )
              .length;
          if (count > maxCount) maxCount = count.toDouble();
          spots.add(FlSpot((6 - i).toDouble(), count.toDouble()));
        }

        return Scaffold(
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(commerceProgramsProvider);
          ref.invalidate(commerceTransactionsProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar.large(
              expandedHeight: 140,
              backgroundColor: colorScheme.surface,
              surfaceTintColor: colorScheme.surface,
              pinned: true,
              automaticallyImplyLeading: true,
              shadowColor: Colors.black.withAlpha(50),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Panel de Control',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                  Text(
                    'Bienvenido, $userName',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'Configurar Comercio',
                  onPressed: () => context.push(AppRoutes.registerCommerce, extra: commerce),
                ),
                const Gap(8),
                Consumer(
                  builder: (context, ref, _) {
                    final unread = ref.watch(unreadCommerceNotificationsCountProvider);
                    return Badge(
                      label: unread > 0 ? Text('$unread') : null,
                      isLabelVisible: unread > 0,
                      child: IconButton(
                        icon: const Icon(Icons.notifications_none_rounded),
                        onPressed: () => context.push(AppRoutes.notifications),
                      ),
                    );
                  },
                ),
                const Gap(8),
              ],
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Gap(8),
                    if (commerce.subscriptionStatus != SubscriptionStatus.active)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade100,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.amber.shade300),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded, color: Colors.amber),
                              const Gap(12),
                              const Expanded(
                                child: Text(
                                  'Tu suscripción no está activa. Esto impedirá el escaneo de QR.',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                              TextButton(
                                onPressed: () async {
                                  try {
                                    debugPrint('Intentando activar comercio: ${commerce.id}');
                                    await FirebaseFirestore.instance
                                        .collection('commerces')
                                        .doc(commerce.id)
                                        .update({'subscription_status': 'active'});
                                    
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('¡Suscripción Activada! Refrescando...')),
                                      );
                                      // Force refresh the commerce provider
                                      ref.invalidate(commercesByOwnerProvider);
                                    }
                                  } catch (e) {
                                    debugPrint('Error activando comercio: $e');
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                                      );
                                    }
                                  }
                                },
                                child: const Text('ACTIVAR AHORA'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // ── Primary KPI Summary (Glassmorphism inspired) ──────────
                    Row(
                      children: [
                        Expanded(
                          child: _KpiGlassCard(
                            label: 'Clientes',
                            value: '$activeClients',
                            icon: Icons.people_alt_rounded,
                            color: colorScheme.primary,
                            onTap: () => context.push(AppRoutes.clients),
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: _KpiGlassCard(
                            label: 'Puntos',
                            value: '$totalPoints',
                            icon: Icons.stars_rounded,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                    const Gap(12),
                    Row(
                      children: [
                        Expanded(
                          child: _KpiGlassCard(
                            label: 'Canjes Hoy',
                            value: '$todayRedeems',
                            icon: Icons.confirmation_number_rounded,
                            color: AppColors.success,
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: _KpiGlassCard(
                            label: 'Favoritos',
                            value: '${commerce.likesCount}',
                            icon: Icons.favorite_rounded,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                    const Gap(12),
                    const Gap(24),

                    // ── Fidelity Card Preview (New Hero Section) ──────────────
                    Text(
                      'Configuración de Fidelidad',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Gap(12),
                    if (programs.isNotEmpty)
                      LoyaltyQuickConfigCard(
                        commerce: commerce,
                        program: programs.first,
                        onTap: () => context.push(
                          AppRoutes.editProgram,
                          extra: programs.first,
                        ),
                      )
                    else
                      _buildEmptyProgramState(context),

                    const Gap(24),
                    
                    // ── Primary Marketing Tools Row ───────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: _QuickActionChip(
                            label: 'Promociones',
                            icon: Icons.campaign_rounded,
                            color: Colors.orange,
                            onTap: () {
                              if (EnvConfig.current.environment == AppEnvironment.prod) {
                                _showComingSoonBottomSheet(context);
                              } else {
                                context.push(AppRoutes.promotions);
                              }
                            },
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: _QuickActionChip(
                            label: 'Beneficios',
                            icon: Icons.shield_moon_rounded,
                            color: Colors.indigoAccent,
                            onTap: () {
                              final currentCommerce = ref.read(currentCommerceProvider);
                              if (currentCommerce != null) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => TierBenefitsConfigScreen(
                                      commerce: currentCommerce,
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),

                    const Gap(32),

                    // ── Elegant Activity Chart ────────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Actividad Semanal',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => context.push(AppRoutes.reports),
                          icon: const Icon(Icons.analytics_rounded, size: 16),
                          label: const Text('Ver Reporte'),
                        ),
                      ],
                    ),
                    const Gap(12),
                    _buildPremiumChart(context, spots, maxCount),

                    const Gap(32),

                    // ── Recent Activity Feed ──────────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Últimas Operaciones',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push(AppRoutes.history),
                          child: const Text('Ver todas'),
                        ),
                      ],
                    ),
                    const Gap(8),
                  ],
                ),
              ),
            ),

            if (transactions.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: AppEmptyState(
                  icon: Icons.bar_chart_rounded,
                  title: 'Sin actividad reciente',
                  message:
                      'Las transacciones aparecerán aquí cuando los clientes escaneen su QR.',
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  if (index >= transactions.length) return null;
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 4,
                    ),
                    child: _TransactionTile(tx: transactions[index]),
                  );
                }, childCount: math.min(transactions.length, 10)),
              ),
            
            const SliverToBoxAdapter(child: Gap(40)),
          ],
        ),
      ),
    );
  },
);
}

  Widget _buildEmptyProgramState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          const Icon(Icons.add_task_rounded, size: 48, color: Colors.grey),
          const Gap(16),
          const Text(
            'Sin tarjeta activa',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const Gap(8),
          const Text(
            'Crea tu programa de fidelidad para empezar a premiar a tus clientes.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const Gap(24),
          FilledButton.icon(
            onPressed: () => context.push(AppRoutes.createProgram),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Configurar Ahora'),
          ),
        ],
      ),
    );
  }


  Widget _buildPremiumChart(
    BuildContext context,
    List<FlSpot> spots,
    double maxCount,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final now = DateTime.now();

    return Container(
      height: 240,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: colorScheme.outlineVariant.withAlpha(50)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final dayIndex = 6 - value.toInt();
                  if (dayIndex < 0 || dayIndex > 6) return const SizedBox();
                  final date = now.subtract(Duration(days: dayIndex));
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      DateFormat(
                        'E',
                        'es',
                      ).format(date).substring(0, 1).toUpperCase(),
                      style: TextStyle(
                        color: colorScheme.outline,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          minY: 0,
          maxY: maxCount * 1.2,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: colorScheme.primary,
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) =>
                    FlDotCirclePainter(
                      radius: 4,
                      color: Colors.white,
                      strokeWidth: 2.5,
                      strokeColor: colorScheme.primary,
                    ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primary.withAlpha(60),
                    colorScheme.primary.withAlpha(0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoonBottomSheet(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(20),
              blurRadius: 30,
              offset: const Offset(0, -10),
            ),
          ],
        ),
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withAlpha(80),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Gap(24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.campaign_rounded,
                color: Colors.orange,
                size: 40,
              ),
            ),
            const Gap(16),
            const Text(
              '¡Herramientas de Marketing en Camino! 🚀',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
            const Gap(8),
            Text(
              'Estamos construyendo un sistema revolucionario de promociones inteligentes geolocalizadas. Muy pronto podrás enviar alertas y ofertas automáticas directamente a los clientes que se encuentren cerca de tu local comercial.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.colorScheme.outline,
                fontSize: 12,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Gap(24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  '¡ENTENDIDO, ESPERARÉ! 🔥',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
            ),
            const Gap(12),
          ],
        ),
      ),
    );
  }
}

class _KpiGlassCard extends StatelessWidget {
  const _KpiGlassCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: colorScheme.outlineVariant.withAlpha(50)),
          boxShadow: [
            BoxShadow(
              color: color.withAlpha(15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withAlpha(30),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const Gap(12),
            Text(
              value,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: colorScheme.onSurface,
              ),
            ),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.outline,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// ── End of Commerce Dashboard ──

// ── End of Commerce Dashboard ──

// ── Tier Aura Visual ──────────────────────────────────────────────────────────
// ── Dashboard Components ───────────────────────────────────────────────────

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.tx});
  final LoyaltyTransaction tx;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isEarn = tx.type == TransactionType.earn;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(
            isEarn ? Icons.add_circle_outline_rounded : Icons.redeem_rounded,
            color: isEarn ? AppColors.success : AppColors.seed,
          ),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description.isNotEmpty
                      ? tx.description
                      : (isEarn ? 'Puntos ganados' : 'Canje'),
                  style: Theme.of(context).textTheme.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${tx.timestamp.day}/${tx.timestamp.month}/${tx.timestamp.year}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            '${isEarn ? '+' : '-'}${tx.points} ${isEarn ? 'pts' : 'sellos'}',
            style: TextStyle(
              color: isEarn ? AppColors.success : colorScheme.error,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}



class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withAlpha(15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withAlpha(50)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const Gap(8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
