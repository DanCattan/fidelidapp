// lib/presentation/screens/dashboard/dashboard_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Role-aware dashboard. Shows Commerce view or Client view based on [AppUser.role].
// Wired to real Firestore data via Riverpod providers.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:math' as math;

import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/core/services/location_service.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/core/utils/data_seeder.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/client/client_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/gamification/gamification_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/notification/notification_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifications_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:fidelidapp/presentation/widgets/achievements_modal.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:fidelidapp/presentation/widgets/gamified_commerce_card.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fidelidapp/presentation/widgets/global_level_card.dart';
import 'package:gap/gap.dart';
import 'package:fidelidapp/presentation/screens/commerce/tier_benefits_config_screen.dart';
import 'package:fidelidapp/presentation/widgets/commerce/loyalty_quick_config_card.dart';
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
        return user.isCommerce
            ? _CommerceDashboard(userName: user.displayName, userId: user.id)
            : _ClientDashboard(userName: user.displayName, userId: user.id);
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
            .fold(0, (sum, t) => sum + t.points);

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
                _buildDevTools(context, ref, userId),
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
                        const Spacer(), // Empty space for now or balance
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
                            onTap: () => context.push(AppRoutes.promotions),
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

  Widget _buildDevTools(BuildContext context, WidgetRef ref, String userId) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.tune_rounded),
      tooltip: 'Herramientas',
      onSelected: (value) async {
        final currentCommerce = ref.read(currentCommerceProvider);
        final commerceId = currentCommerce?.id;

        if (value == 'seed') {
          if (commerceId == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Error: No hay un comercio activo para poblar.'),
              ),
            );
            return;
          }
          await DataSeeder.seedMockData(commerceId);
          ref.invalidate(commerceProgramsProvider);
          ref.invalidate(commerceTransactionsProvider);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Datos generados correctamente.')),
            );
          }
        } else if (value == 'delete') {
          if (commerceId == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Error: No hay un comercio activo para limpiar.'),
              ),
            );
            return;
          }
          await DataSeeder.deleteMockData(commerceId);
          ref.invalidate(commerceProgramsProvider);
          ref.invalidate(commerceTransactionsProvider);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Datos eliminados correctamente.')),
            );
          }
        } else if (value == 'create_dev_commerce') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Creando comercio mock...'), duration: Duration(seconds: 1)),
          );
          try {
            await DataSeeder.seedMyCommerce(userId);
            // Invalidate EVERYTHING commerce-related
            ref.invalidate(authProvider);
            ref.invalidate(currentCommerceProvider);
            ref.invalidate(commercesByOwnerProvider);
            ref.invalidate(commerceProgramsProvider);
            
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('✅ Comercio mock creado. Refrescando...')),
              );
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('❌ Error al crear: $e')),
              );
            }
          }
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'create_dev_commerce',
          child: Text('Crear Mi Local (Mock)'),
        ),
        const PopupMenuItem(value: 'seed', child: Text('Generar Datos (Mock)')),
        const PopupMenuItem(
          value: 'delete',
          child: Text('Limpiar Todo (Mock)'),
        ),
      ],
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

// ── Client Dashboard ───────────────────────────────────────────────────────
class _ClientDashboard extends ConsumerStatefulWidget {
  const _ClientDashboard({required this.userName, required this.userId});
  final String userName;
  final String userId;

  @override
  ConsumerState<_ClientDashboard> createState() => _ClientDashboardState();
}

class _ClientDashboardState extends ConsumerState<_ClientDashboard> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(
        () => _searchQuery = _searchController.text.toLowerCase().trim(),
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showTierGuide(BuildContext ctx) {
    final colorScheme = Theme.of(ctx).colorScheme;
    final textTheme = Theme.of(ctx).textTheme;
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.90,
        expand: false,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: const EdgeInsets.only(top: 20),
          child: SingleChildScrollView(
            controller: scrollCtrl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant.withAlpha(100),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                ),
                const Gap(32),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Camino a Leyenda',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const Gap(8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    'Mejora tu rango interactuando con tus locales favoritos y obtén acceso a beneficios exclusivos.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.outline,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const Gap(32),

                // ── How it works Stepper ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildStepCard(ctx, Icons.storefront_rounded, 'Visita', 'Locales\nasociados.')),
                      const Gap(12),
                      Expanded(child: _buildStepCard(ctx, Icons.qr_code_scanner_rounded, 'Escanea', 'Tu código\nen caja.')),
                      const Gap(12),
                      Expanded(child: _buildStepCard(ctx, Icons.workspace_premium_rounded, 'Asciende', 'Gana EXP\ny destaca.')),
                    ],
                  ),
                ),

                const Gap(40),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'RANGOS GLOBALES',
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: colorScheme.outline,
                    ),
                  ),
                ),
                const Gap(16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      _elegantTierRow(ctx, Icons.person_outline_rounded, 'Iniciado', '0', const Color(0xFF78909C), colorScheme),
                      _elegantTierRow(ctx, Icons.explore_rounded, 'Explorador', '100', const Color(0xFF26A69A), colorScheme),
                      _elegantTierRow(ctx, Icons.emoji_events_rounded, 'Oro', '300', Colors.amber.shade600, colorScheme),
                      _elegantTierRow(ctx, Icons.workspace_premium_rounded, 'Platino', '1,500', const Color(0xFF00BCD4), colorScheme),
                      _elegantTierRow(ctx, Icons.diamond_rounded, 'Diamante', '6,000', const Color(0xFF9C27B0), colorScheme),
                      _elegantTierRow(ctx, Icons.auto_awesome_rounded, 'Leyenda', '12,000+', const Color(0xFFFF6D3B), colorScheme),
                    ],
                  ),
                ),
                const Gap(48),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepCard(BuildContext context, IconData icon, String title, String subtitle) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primaryContainer.withAlpha(120),
            theme.colorScheme.surfaceContainerHighest.withAlpha(60),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.primary.withAlpha(40)),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withAlpha(15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withAlpha(30),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 24),
          ),
          const Gap(12),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
            textAlign: TextAlign.center,
          ),
          const Gap(4),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
              height: 1.2,
              fontSize: 11,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _elegantTierRow(BuildContext context, IconData icon, String title, String minPoints, Color iconColor, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const Gap(16),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface.withAlpha(220),
              ),
            ),
          ),
          Text(
            '$minPoints pts',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final clientAsync = ref.watch(currentClientProvider);
    final lobbyAsync = ref.watch(gamifiedLobbyCommercesProvider);
    final progressAsync = ref.watch(clientProgressStreamProvider);
    final locationAsync = ref.watch(userLocationProvider);
    final locationService = ref.read(locationServiceProvider);

    final client = clientAsync.asData?.value;

    // Primary source is the totalPoints in the client document (calculated by Backend)
    int totalPoints = client?.totalPoints ?? 0;

    // If the client document hasn't been updated yet, we can fallback to summing
    // current progress, but totalPoints is preferred as it's the consolidated truth.
    if (totalPoints == 0 &&
        progressAsync.hasValue &&
        progressAsync.value!.isNotEmpty) {
      totalPoints = progressAsync.value!.fold(0, (sum, p) => sum + p.totalExp);
    }

    // GlobalLevelCard handles tier calculation internally


    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hola, ${widget.userName} 👋', style: textTheme.titleMedium),
            Text('Descubre locales', style: textTheme.bodySmall),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: 'Cómo ganar puntos',
            onPressed: () => _showTierGuide(context),
          ),
          IconButton(
            icon: const Icon(Icons.workspace_premium),
            color: Colors.amber.shade600,
            tooltip: 'Mis Medallas',
            onPressed: () {
              showAchievementsModal(context, client);
            },
          ),
          Consumer(
            builder: (context, ref, _) {
              final unread = ref.watch(unreadNotificationsCountProvider);
              return Badge(
                label: unread > 0 ? Text('$unread') : null,
                isLabelVisible: unread > 0,
                child: IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () => context.push(AppRoutes.notifications),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.collections_bookmark_rounded),
            tooltip: 'Mi Pasaporte',
            color: colorScheme.primary,
            onPressed: () => context.push(AppRoutes.rutas),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(currentClientProvider);
          ref.invalidate(gamifiedLobbyCommercesProvider);
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            // ── Localidad Selector ───────────────────────────────────────────
            locationAsync.when(
              data: (loc) => _buildLocalityBar(context, ref, loc),
              loading: () => _buildLocalityBar(
                context,
                ref,
                const UserLocation(latitude: 0, longitude: 0, city: 'Detectando...'),
                isLoading: true,
              ),
              error: (err, _) => _buildLocalityBar(
                context,
                ref,
                const UserLocation(latitude: 0, longitude: 0, city: 'Error de ubicación'),
                isError: true,
              ),
            ),
            const Gap(12),

            // ── Tier Visual Aura ─────────────────────────────────────────────
            if (client != null)
              GlobalLevelCard(client: client, isCompact: true),
            const Gap(20),

            // ── Quick Stats Strip ─────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: _QuickStatPill(
                    icon: Icons.storefront_rounded,
                    label: 'Comercios',
                    value: '${progressAsync.asData?.value.length ?? 0}',
                    color: colorScheme.primary,
                  ),
                ),
                const Gap(10),
                Expanded(
                  child: _QuickStatPill(
                    icon: Icons.card_giftcard_rounded,
                    label: 'Canjes',
                    value:
                        progressAsync.hasValue &&
                            progressAsync.value!.isNotEmpty
                        ? '${progressAsync.value!.fold(0, (s, p) => s + p.redemptionsCount)}'
                        : '0',
                    color: const Color(0xFF4CAF50),
                  ),
                ),
                const Gap(10),
                Expanded(
                  child: _QuickStatPill(
                    icon: Icons.stars_rounded,
                    label: 'Sellos',
                    value:
                        progressAsync.hasValue &&
                            progressAsync.value!.isNotEmpty
                        ? '${progressAsync.value!.fold(0, (s, p) => s + p.currentStamps)}'
                        : '0',
                    color: const Color(0xFFFF6D3B),
                  ),
                ),
              ],
            ),
            const Gap(24),

            // ── Section header + Live Search ──────────────────────────────────
            Text(
              'Explora',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const Gap(12),
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Buscar comercios, cafés, premios...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: _searchController.clear,
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const Gap(16),

            // ── Commerce List (filtered in real time) ─────────────────────────
            lobbyAsync.when(
              loading: () => const Center(child: AppLoadingIndicator()),
              error: (e, _) => Text('Error: $e'),
              data: (allCommerces) {
                final userLoc = locationAsync.value;
                final uCity = userLoc?.city.trim().toLowerCase() ?? '';

                // 1. GLOBAL SEARCH FILTER (applies to all commerces)
                final filtered = _searchQuery.isEmpty
                    ? allCommerces
                    : allCommerces.where((c) {
                        final search = _searchQuery.toLowerCase();
                        return c.name.toLowerCase().contains(search) ||
                            c.category.toLowerCase().contains(search) ||
                            (c.shortDescription?.toLowerCase().contains(search) ?? false);
                      }).toList();

                // 2. ENHANCED RANKING & SORTING (The "Big App" way)
                // We don't hide commerces anymore; we rank them.
                final sorted = filtered.toList()..sort((a, b) {
                  // Rank 1: City match
                  final aCityMatch = (a.city ?? '').trim().toLowerCase() == uCity;
                  final bCityMatch = (b.city ?? '').trim().toLowerCase() == uCity;

                  if (aCityMatch != bCityMatch) {
                    return aCityMatch ? -1 : 1;
                  }

                  // Rank 2: Proximity (if coordinates available)
                  if (userLoc != null &&
                      a.latitude != null && a.longitude != null &&
                      b.latitude != null && b.longitude != null) {
                    final distA = locationService.getDistanceInMeters(
                      userLoc.latitude, userLoc.longitude, a.latitude!, a.longitude!);
                    final distB = locationService.getDistanceInMeters(
                      userLoc.latitude, userLoc.longitude, b.latitude!, b.longitude!);
                    return distA.compareTo(distB);
                  }

                  return 0;
                });

                if (sorted.isEmpty) {
                  return _searchQuery.isNotEmpty
                      ? _buildNoSearchResults(context, colorScheme, textTheme)
                      : const AppEmptyState(
                          icon: Icons.store_outlined,
                          title: 'Aún no hay locales',
                          message: 'Los comercios afiliados aparecerán aquí pronto.',
                        );
                }

                return Column(
                  children: sorted.map((c) {
                    double? distance;
                    if (userLoc != null && c.latitude != null && c.longitude != null) {
                      distance = locationService.getDistanceInMeters(
                        userLoc.latitude,
                        userLoc.longitude,
                        c.latitude!,
                        c.longitude!,
                      );
                    }
                    return GamifiedCommerceCard(
                      commerce: c,
                      distanceInMeters: distance,
                      onTap: () => context.push(AppRoutes.commerceDetail, extra: c),
                    );
                  }).toList(),
                );
              },
            ),

            const Gap(32),
          ],
        ),
      ),
    );
  }

  Widget _buildLocalityBar(
    BuildContext context,
    WidgetRef ref,
    UserLocation location, {
    bool isLoading = false,
    bool isError = false,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => _showManualCityPicker(context, ref),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withAlpha(100),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withAlpha(isLoading ? 200 : 50),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isLoading
                  ? Icons.sync_rounded
                  : (isError ? Icons.location_off_rounded : Icons.location_on_rounded),
              color: isError ? Colors.red : theme.colorScheme.primary,
              size: 20,
            ),
            const Gap(12),
            Expanded(
              child: Text(
                location.city,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: isLoading ? theme.colorScheme.outline : null,
                ),
              ),
            ),
            Icon(
              Icons.unfold_more_rounded,
              size: 18,
              color: theme.colorScheme.outline,
            ),
          ],
        ),
      ),
    );
  }

  void _showManualCityPicker(BuildContext context, WidgetRef ref) {
    final cities = ref.read(supportedCitiesProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(ctx).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Selecciona tu ciudad',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const Gap(16),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.5,
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: cities.length,
                itemBuilder: (context, index) {
                  final city = cities[index];
                  return ListTile(
                    title: Text(
                      city,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    leading: const Icon(Icons.location_city_rounded),
                    onTap: () {
                      ref.read(userLocationProvider.notifier).updateCity(city);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoSearchResults(BuildContext context, ColorScheme colorScheme, TextTheme textTheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 56,
            color: colorScheme.outlineVariant,
          ),
          const Gap(12),
          Text(
            'Sin resultados para "$_searchQuery"',
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.outline,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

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

// ── Quick Stat Pill ────────────────────────────────────────────────────────────
class _QuickStatPill extends StatelessWidget {
  const _QuickStatPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      clipBehavior: Clip.antiAlias,
      height: 88,
      decoration: BoxDecoration(
        color: isDark ? color.withAlpha(28) : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(isDark ? 60 : 30), width: 1),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -18,
            right: -18,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withAlpha(isDark ? 55 : 35),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: TextStyle(
                        color: color,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: color.withAlpha(isDark ? 45 : 28),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, color: color, size: 13),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  value,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w900,
                    fontSize: 26,
                    height: 1.0,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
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
