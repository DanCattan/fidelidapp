// lib/presentation/screens/account/account_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Unified profile + settings screen for both Clients and Commerce users.
// Minimalist, premium redesign.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/subscription_status.dart';
import 'package:fidelidapp/domain/entities/subscription_tier.dart' as sub;
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/screens/client/client_gifts_screen.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/client/client_notifier.dart';

import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/settings/theme_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:fidelidapp/presentation/widgets/global_level_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

// ── Root Screen ───────────────────────────────────────────────────────────────

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return authState.when(
      loading: () => const Scaffold(body: Center(child: AppLoadingIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (user) {
        if (user == null) {
          return const Scaffold(body: Center(child: Text('Sesión no encontrada')));
        }

        // If user is logged in but role is unknown or not commerce, we show a fallback
        if (!user.isCommerce) {
          return _ClientAccountScreen(user: user);
        }

        return _CommerceAccountScreen(user: user);
      },
    );
  }
}

// ── User Header (Minimalist) ──────────────────────────────────────────────────

class _UserHeader extends StatelessWidget {
  const _UserHeader({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Center(
          child: Stack(
            children: [
              GestureDetector(
                onTap: () => context.push(AppRoutes.editProfile),
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.seed.withAlpha(50), width: 4),
                    image: (user.photoUrl != null && user.photoUrl!.trim().isNotEmpty)
                        ? DecorationImage(
                            image: CachedNetworkImageProvider(user.photoUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: (user.photoUrl == null || user.photoUrl!.trim().isEmpty)
                      ? Center(
                          child: Text(
                            (user.displayName.isNotEmpty)
                                ? user.displayName.substring(0, 1).toUpperCase()
                                : '?',
                            style: textTheme.displaySmall?.copyWith(
                              color: AppColors.seed,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: () => context.push(AppRoutes.editProfile),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.seed,
                      shape: BoxShape.circle,
                      border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 3),
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: user.isCommerce ? Colors.blue.withAlpha(30) : Colors.green.withAlpha(30),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            user.isCommerce ? 'MODO COMERCIO' : 'MODO CLIENTE',
            style: TextStyle(
              color: user.isCommerce ? Colors.blue : Colors.green,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const Gap(10),
        Text(
          user.displayName.isEmpty ? 'Usuario' : user.displayName, 
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: Colors.black)
        ),
        const Gap(2),
        Text(
          user.email,
          style: textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withAlpha(180),
          ),
        ),
      ],
    );
  }
}

// ── Commerce Dashboard ────────────────────────────────────────────────────────

class _CommerceAccountScreen extends ConsumerStatefulWidget {
  const _CommerceAccountScreen({required this.user});
  final AppUser user;

  @override
  ConsumerState<_CommerceAccountScreen> createState() => _CommerceAccountScreenState();
}

// ── Constants for Mock Data ──────────────────────────────────────────────────
const _mockLogo = 'https://images.unsplash.com/photo-1594914141274-74c4353c512d?w=200&h=200&fit=crop';


class _CommerceAccountScreenState extends ConsumerState<_CommerceAccountScreen> {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final commerceAsync = ref.watch(commercesByOwnerProvider);
    final commerce = ref.watch(currentCommerceProvider);
    final isPremium = commerce?.subscriptionStatus == SubscriptionStatus.active && 
                     commerce?.subscriptionTier == sub.SubscriptionTier.pro;

    if (commerceAsync.isLoading && commerce == null) {
      return const Scaffold(
        body: Center(child: AppLoadingIndicator()),
      );
    }

    final hasError = commerceAsync.hasError;
    // Special handling for permission-denied errors (often happens on physical devices/emulators)
    final isPermissionError = commerceAsync.error?.toString().contains('permission-denied') ?? false;
    final errorMessage = isPermissionError 
        ? 'Error de Permisos: Verifica que tu cuenta sea de tipo Comercio.' 
        : (commerceAsync.error?.toString() ?? 'Error desconocido');

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Administración', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Cerrar Sesión',
            onPressed: () => ref.read(authProvider.notifier).signOut(),
          ),
          const Gap(8),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(commercesByOwnerProvider);
            ref.invalidate(authProvider);
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            children: [
              // ── Debug Header (Solo para pruebas) ─────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                color: Colors.blue.withAlpha(20),
                child: const Text('INFO: Arrastra hacia abajo para sincronizar', 
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blue)),
              ),
              const Gap(16),
              _UserHeader(user: widget.user),
              const Divider(height: 48, thickness: 1),
  
              if (hasError)
                _buildErrorCard(context, ref, errorMessage)
              else ...[
              _buildBusinessHealthCard(context, colorScheme, commerce, isPremium),
              const Gap(24),
              if (commerce == null || !commerce.isComplete)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.withAlpha(50)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.auto_awesome, color: Colors.amber, size: 16),
                      Gap(8),
                      Expanded(
                        child: Text(
                          'MODO DEMO: Usando imágenes de prueba',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.orange),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
  
            const Gap(32),
            Text('Gestión del Local', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.primary)),
            const Gap(12),
            _SettingsListContainer(
              children: [
                _SettingsTile(
                  icon: Icons.notifications_active_rounded,
                  title: 'Actividad Reciente',
                  onTap: () => context.push(AppRoutes.commerceNotifications),
                ),
                _SettingsTile(
                  icon: Icons.storefront_rounded,
                  title: 'Editar Datos del Local',
                  onTap: () => context.push(AppRoutes.registerCommerce, extra: commerce),
                ),
                _SettingsTile(
                  icon: Icons.card_giftcard_rounded,
                  title: 'Regalos Sorpresa',
                  onTap: () => context.push(AppRoutes.surpriseGifts),
                ),
              ],
            ),
            const Gap(32),
            Text('Cuenta', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.primary)),
            const Gap(12),
            _SettingsListContainer(
              children: [
                _SettingsTile(
                  icon: Icons.lock_rounded,
                  title: 'Seguridad',
                  onTap: () {},
                ),
                _ThemeToggleTile(ref: ref),
              ],
            ),
            const Gap(48),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.error,
                side: BorderSide(color: colorScheme.error.withAlpha(50)),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar Sesión', style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: () => ref.read(authProvider.notifier).signOut(),
            ),
            const Gap(32),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildErrorCard(BuildContext context, WidgetRef ref, String error) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withAlpha(50),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.error.withAlpha(100)),
      ),
      child: Column(
        children: [
          Icon(Icons.warning_amber_rounded, color: colorScheme.error, size: 32),
          const Gap(12),
          Text(
            'Error al cargar datos del local',
            style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.error),
          ),
          const Gap(8),
          Text(
            'Faltan campos obligatorios o el formato es incorrecto.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: colorScheme.onErrorContainer),
          ),
          const Gap(16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => ref.invalidate(commercesByOwnerProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
              const Gap(8),
              FilledButton.tonal(
                onPressed: () => context.push(AppRoutes.registerCommerce),
                child: const Text('Completar Datos'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessHealthCard(BuildContext context, ColorScheme colorScheme, Commerce? commerce, bool isPremium) {
    final effectiveLogo = (commerce?.logoUrl != null && commerce!.logoUrl!.isNotEmpty) ? commerce.logoUrl! : _mockLogo;
    final effectiveName = (commerce?.name != null && commerce!.name.isNotEmpty) ? commerce.name : 'Mi Comercio Demo';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        gradient: LinearGradient(
          colors: isPremium 
            ? [colorScheme.primaryContainer, colorScheme.primary.withAlpha(30)]
            : [colorScheme.surfaceContainerHigh, colorScheme.surfaceContainer],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.outlineVariant.withAlpha(50)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              shape: BoxShape.circle,
              image: DecorationImage(
                image: CachedNetworkImageProvider(effectiveLogo),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const Gap(16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  effectiveName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                ),
                Text(
                  isPremium ? 'Plan Pro Activo' : 'Plan Lite (Testing)',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isPremium ? colorScheme.primary : colorScheme.onSurface.withAlpha(160),
                    fontWeight: isPremium ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          const Gap(8),
          FilledButton.tonal(
            onPressed: () => context.push(AppRoutes.registerCommerce, extra: commerce),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: Text(commerce == null || !commerce.isComplete ? 'Completar' : 'Editar'),
          ),
        ],
      ),
    );
  }
}

// ── Client Profile ────────────────────────────────────────────────────────────

class _ClientAccountScreen extends ConsumerStatefulWidget {
  const _ClientAccountScreen({required this.user});
  final AppUser user;

  @override
  ConsumerState<_ClientAccountScreen> createState() => _ClientAccountScreenState();
}

class _ClientAccountScreenState extends ConsumerState<_ClientAccountScreen> {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final clientAsync = ref.watch(currentClientProvider);
    final txAsync = ref.watch(clientTransactionsProvider);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Mi Perfil', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          _UserHeader(user: widget.user),
          const Gap(32),

          clientAsync.when(
            loading: () => const AppLoadingIndicator(),
            error: (e, _) => const SizedBox(),
            data: (client) {
              if (client == null) return const SizedBox();
              return GlobalLevelCard(client: client, isCompact: false);
            },
          ),
          const Gap(32),

          Text('Resumen', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.primary)),
          const Gap(12),
          
          txAsync.when(
            loading: () => const SizedBox(height: 80, child: AppLoadingIndicator()),
            error: (_,__) => const SizedBox(),
            data: (txs) {
              final stamps = txs.where((t) => t.type == TransactionType.earn).length;
              final redeems = txs.where((t) => t.type == TransactionType.redeem).length;
              return Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      title: 'Sellos Obtenidos',
                      value: stamps.toString(),
                      icon: Icons.star_rounded,
                      color: AppColors.seed,
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: _MetricCard(
                      title: 'Premios Canjeados',
                      value: redeems.toString(),
                      icon: Icons.local_activity_rounded,
                      color: Colors.orange.shade400,
                    ),
                  ),
                ],
              );
            }
          ),
          const Gap(12),
          _GiftsEntryTile(),
          
          const Gap(32),
          Text('Ajustes', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.primary)),
          const Gap(12),
          _SettingsListContainer(
            children: [
              _SettingsTile(
                icon: Icons.person_rounded,
                title: 'Datos Personales',
                onTap: () => context.push(AppRoutes.editProfile),
              ),
              _SettingsTile(
                icon: Icons.security_rounded,
                title: 'Privacidad y Seguridad',
                onTap: () {},
              ),
              _ThemeToggleTile(ref: ref),
            ],
          ),
          const Gap(48),

          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.error,
              side: BorderSide(color: colorScheme.error.withAlpha(50)),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Cerrar Sesión', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () => ref.read(authProvider.notifier).signOut(),
          ),
          const Gap(24),
          Center(
            child: TextButton(
              onPressed: () => _showDeleteAccountDialog(context, ref),
              child: Text('Eliminar mi cuenta', style: TextStyle(color: colorScheme.error.withAlpha(150))),
            ),
          ),
          const Gap(32),
        ],
      ),
    );
  }
  
  void _showDeleteAccountDialog(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog<void>(
      context: context,
      builder: (ctx) => _DeleteAccountDialog(
        colorScheme: colorScheme,
        onConfirm: () async {
          Navigator.pop(ctx);
          try {
            await ref.read(authProvider.notifier).deleteAccount();
          } on Exception catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
            }
          }
        },
      ),
    );
  }
}

// ── Common UI Components ──────────────────────────────────────────────────────

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.title, required this.value, required this.icon, required this.color});
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant.withAlpha(100)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withAlpha(30), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const Gap(16),
          Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
          Text(title, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurface.withAlpha(150))),
        ],
      ),
    );
  }
}

class _SettingsListContainer extends StatelessWidget {
  const _SettingsListContainer({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant.withAlpha(100)),
      ),
      child: Column(
        children: children.asMap().entries.map((entry) {
          final isLast = entry.key == children.length - 1;
          return Column(
            children: [
              entry.value,
              if (!isLast) Divider(height: 1, indent: 56, color: cs.outlineVariant.withAlpha(80)),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.icon, required this.title, this.onTap, this.badgeCount = 0});
  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: cs.surfaceContainerHigh, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: cs.onSurfaceVariant),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badgeCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: cs.error, borderRadius: BorderRadius.circular(12)),
              child: Text('$badgeCount', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          if (badgeCount > 0) const Gap(8),
          Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant.withAlpha(100)),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _ThemeToggleTile extends StatelessWidget {
  const _ThemeToggleTile({required this.ref});
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeProvider) == ThemeMode.dark;
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: cs.surfaceContainerHigh, shape: BoxShape.circle),
        child: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, size: 20, color: cs.onSurfaceVariant),
      ),
      title: const Text('Modo Oscuro', style: TextStyle(fontWeight: FontWeight.w600)),
      trailing: Switch(
        value: isDark,
        onChanged: (_) => ref.read(themeProvider.notifier).toggle(),
      ),
    );
  }
}

class _GiftsEntryTile extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final giftsAsync = ref.watch(clientGiftsProvider);
    final count = giftsAsync.asData?.value.where((g) => !g.isExpired).length ?? 0;

    return GestureDetector(
      onTap: () => context.push(AppRoutes.clientGifts),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: count > 0 ? cs.primaryContainer : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.outlineVariant.withAlpha(80)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: cs.surface.withAlpha(150), shape: BoxShape.circle),
              child: Icon(Icons.card_giftcard_rounded, color: count > 0 ? cs.primary : cs.onSurfaceVariant),
            ),
            const Gap(16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Regalos Sorpresa', style: TextStyle(fontWeight: FontWeight.bold, color: count > 0 ? cs.onPrimaryContainer : null)),
                  Text(count > 0 ? 'Tienes $count regalo(s) listo(s)' : 'Comienza a canjear premios', style: TextStyle(fontSize: 12, color: count > 0 ? cs.onPrimaryContainer.withAlpha(200) : cs.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: count > 0 ? cs.onPrimaryContainer : cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

// ── Delete Account Dialog ─────────────────────────────────────────────────────

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.colorScheme, required this.onConfirm});
  final ColorScheme colorScheme;
  final VoidCallback onConfirm;
  @override State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();
  bool _canDelete = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() => _canDelete = _controller.text.trim().toUpperCase() == 'ELIMINAR');
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = widget.colorScheme;
    return AlertDialog(
      title: const Text('¿Eliminar cuenta?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Esta acción es permanente. Para confirmar, escribe "ELIMINAR" abajo.'),
          const Gap(16),
          TextField(
            controller: _controller,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'ELIMINAR', border: OutlineInputBorder()),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _canDelete ? cs.error : cs.surfaceContainerHigh),
          onPressed: _canDelete ? widget.onConfirm : null,
          child: const Text('Confirmar'),
        ),
      ],
    );
  }
}
