// lib/presentation/screens/subscription/subscription_expired_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Paywall screen shown when a Commerce's subscription has expired.
// No route can bypass this — the GoRouter redirect guard enforces it.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

/// Shows a mock payment dialog
Future<void> _showMockPaymentDialog(
  BuildContext context,
  String planName,
) async {
  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Simulación de Pago'),
      content: Text(
        'Has seleccionado el $planName. \nEn este punto se debería redirigir a MercadoPago o Stripe para procesar el cargo.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    ),
  );
}

/// Paywall shown to a Commerce user whose subscription has expired.
class SubscriptionExpiredScreen extends ConsumerWidget {
  /// Creates [SubscriptionExpiredScreen].
  const SubscriptionExpiredScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ── Illustration ─────────────────────────────────────────────
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_clock_rounded,
                  size: 64,
                  color: colorScheme.onErrorContainer,
                ),
              ),
              const Gap(32),

              // ── Copy ─────────────────────────────────────────────────────
              Text(
                'Suscripción Expirada',
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              const Gap(12),
              Text(
                'Tu suscripción de comercio ha vencido. Para continuar usando '
                'FidelidApp y administrar tus programas de fidelidad, '
                'renueva tu plan.',
                style: textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const Gap(40),

              // ── Subscription Plan Cards ───────────────────────────────────
              _PlanCard(
                name: 'Plan Mensual',
                price: '\$9.99/mes',
                features: const [
                  'Programas de puntos ilimitados',
                  'Hasta 500 clientes activos',
                  'Analíticas básicas',
                ],
                isPrimary: false,
                onSelect: () {
                  _showMockPaymentDialog(context, 'Plan Mensual');
                },
              ),
              const Gap(16),
              _PlanCard(
                name: 'Plan Anual',
                price: '\$89.99/año',
                badge: '25% OFF',
                features: const [
                  'Programas de puntos ilimitados',
                  'Clientes ilimitados',
                  'Analíticas avanzadas + exportación',
                  'Soporte prioritario',
                ],
                isPrimary: true,
                onSelect: () {
                  _showMockPaymentDialog(context, 'Plan Anual');
                },
              ),
              const Gap(32),

              // ── Sign Out ──────────────────────────────────────────────────
              TextButton.icon(
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Cerrar sesión'),
                onPressed: () => ref.read(authProvider.notifier).signOut(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.name,
    required this.price,
    required this.features,
    required this.isPrimary,
    required this.onSelect,
    this.badge,
  });

  final String name;
  final String price;
  final List<String> features;
  final bool isPrimary;
  final VoidCallback onSelect;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: isPrimary
            ? LinearGradient(
                colors: [AppColors.seed, colorScheme.tertiary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isPrimary ? null : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: isPrimary
            ? null
            : Border.all(color: colorScheme.outlineVariant),
        boxShadow: isPrimary
            ? [
                BoxShadow(
                  color: AppColors.seed.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                name,
                style: textTheme.titleMedium?.copyWith(
                  color: isPrimary ? Colors.white : colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (badge != null) ...[
                const Gap(8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badge!,
                    style: textTheme.labelSmall?.copyWith(
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                price,
                style: textTheme.titleMedium?.copyWith(
                  color: isPrimary ? Colors.white : colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const Gap(12),
          ...features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: isPrimary ? Colors.white70 : colorScheme.primary,
                  ),
                  const Gap(8),
                  Text(
                    f,
                    style: textTheme.bodySmall?.copyWith(
                      color: isPrimary
                          ? Colors.white.withValues(alpha: 0.9)
                          : colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Gap(16),
          SizedBox(
            width: double.infinity,
            child: isPrimary
                ? FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.seed,
                    ),
                    onPressed: onSelect,
                    child: const Text('Suscribirme Ahora'),
                  )
                : OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: colorScheme.outline),
                    ),
                    onPressed: onSelect,
                    child: const Text('Seleccionar'),
                  ),
          ),
        ],
      ),
    );
  }
}
