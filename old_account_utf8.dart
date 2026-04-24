// lib/presentation/screens/account/account_screen.dart
// ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ
// Unified profile + settings screen for both Clients and Commerce users.
// ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fidelidapp/core/env/app_environment.dart';
import 'package:fidelidapp/core/env/env_config.dart';
import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/client/client_notifier.dart';
import 'package:fidelidapp/presentation/screens/client/client_gifts_screen.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifications_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/settings/theme_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fidelidapp/presentation/widgets/global_level_card.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

// ÔöÇÔöÇ Root Screen ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return authState.when(
      loading: () => const Scaffold(body: Center(child: AppLoadingIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (user) {
        if (user == null) return const Scaffold(body: SizedBox.shrink());
        return user.isCommerce
            ? _CommerceAccountScreen(user: user)
            : _ClientAccountScreen(user: user);
      },
    );
  }
}

// ÔöÇÔöÇ User Header ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _UserHeader extends StatelessWidget {
  const _UserHeader({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Center(
          child: Stack(
            children: [
              GestureDetector(
                onTap: () => context.push(AppRoutes.editProfile),
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: colorScheme.primaryContainer,
                  backgroundImage: user.photoUrl != null
                      ? CachedNetworkImageProvider(user.photoUrl!)
                      : null,
                  child: user.photoUrl == null
                      ? Text(
                          user.displayName.isNotEmpty
                              ? user.displayName.substring(0, 1).toUpperCase()
                              : '?',
                          style: textTheme.displayLarge?.copyWith(
                            color: colorScheme.primary,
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
                  child: const CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.seed,
                    child: Icon(
                      Icons.edit_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Gap(16),
        Text(user.displayName, style: textTheme.headlineMedium),
        Text(
          user.email,
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurface.withAlpha(140),
          ),
        ),
        const Gap(4),
        TextButton.icon(
          icon: const Icon(Icons.edit_rounded, size: 14),
          onPressed: () => context.push(AppRoutes.editProfile),
          label: const Text('Editar Perfil'),
          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
        ),
        const Gap(4),
        Chip(
          avatar: Icon(
            user.isCommerce ? Icons.store_rounded : Icons.loyalty_rounded,
            size: 16,
          ),
          label: Text(
            user.isCommerce ? 'Comercio' : 'Cliente',
            style: textTheme.labelSmall,
          ),
          backgroundColor: colorScheme.primaryContainer,
        ),
        if (EnvConfig.current.environment == AppEnvironment.dev) ...[
          const Gap(8),
          Consumer(
            builder: (context, ref, _) => TextButton.icon(
              icon: const Icon(Icons.swap_horiz_rounded),
              label: Text(
                'DEV: Cambiar a ${user.isCommerce ? "Cliente" : "Comercio"}',
              ),
              onPressed: () async {
                try {
                  final newRole = user.isCommerce ? 'client' : 'commerce';
                  await ref.read(authProvider.notifier).updateRole(user.id, newRole);
                  if (context.mounted) {
                    ref.invalidate(commerceProgramsProvider);
                    ref.invalidate(commerceTransactionsProvider);
                    ref.invalidate(currentClientProvider);
                    ref.invalidate(activeProgramsProvider);
                    ref.invalidate(clientTransactionsProvider);
                    context.go('/');
                  }
                } on Exception catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
            ),
          ),
        ],
      ],
    );
  }
}

// ÔöÇÔöÇ Commerce Account Screen ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _CommerceAccountScreen extends ConsumerStatefulWidget {
  const _CommerceAccountScreen({required this.user});
  final AppUser user;

  @override
  ConsumerState<_CommerceAccountScreen> createState() =>
      _CommerceAccountScreenState();
}

class _CommerceAccountScreenState
    extends ConsumerState<_CommerceAccountScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Cuenta'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person_rounded), text: 'Perfil'),
            Tab(icon: Icon(Icons.bar_chart_rounded), text: 'Estad├¡sticas'),
            Tab(icon: Icon(Icons.settings_rounded), text: 'Config'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _CommerceProfileView(user: widget.user),
          _CommerceStatsView(user: widget.user),
          _CommerceSettingsView(user: widget.user, ref: ref, colorScheme: colorScheme),
        ],
      ),
    );
  }
}

// ÔöÇÔöÇ Commerce Profile View ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _CommerceProfileView extends StatelessWidget {
  const _CommerceProfileView({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _UserHeader(user: user),
        const Gap(24),
      ],
    );
  }
}

// ÔöÇÔöÇ Commerce Stats View ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _CommerceStatsView extends ConsumerWidget {
  const _CommerceStatsView({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final txAsync = ref.watch(commerceTransactionsProvider);
    final programsAsync = ref.watch(commerceProgramsProvider);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Estad├¡sticas', style: textTheme.headlineSmall),
        const Gap(16),
        programsAsync.when(
          loading: () => const AppLoadingIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (programs) => Card(
            elevation: 0,
            color: colorScheme.primaryContainer,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Programas Activos', style: textTheme.titleMedium),
                  const Gap(8),
                  Text(
                    '${programs.where((p) => p.isActive).length}',
                    style: textTheme.displaySmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Gap(12),
        txAsync.when(
          loading: () => const AppLoadingIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (txs) {
            final stamps = txs.where((t) => t.type == TransactionType.earn).length;
            final redeems = txs.where((t) => t.type == TransactionType.redeem).length;
            return Row(
              children: [
                Expanded(
                  child: Card(
                    elevation: 0,
                    color: colorScheme.secondaryContainer,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.star_rounded),
                          const Gap(8),
                          Text('$stamps',
                              style: textTheme.headlineLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          Text('Sellos', style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                ),
                const Gap(12),
                Expanded(
                  child: Card(
                    elevation: 0,
                    color: colorScheme.tertiaryContainer,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.card_giftcard_rounded),
                          const Gap(8),
                          Text('$redeems',
                              style: textTheme.headlineLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          Text('Canjes', style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// ÔöÇÔöÇ Commerce Settings View ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _CommerceSettingsView extends ConsumerWidget {
  const _CommerceSettingsView({
    required this.user,
    required this.ref,
    required this.colorScheme,
  });
  final AppUser user;
  final WidgetRef ref;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = colorScheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // ÔöÇÔöÇ Configurar Comercio Card ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ
        Consumer(
          builder: (ctx, cRef, _) {
            final commerce = cRef.watch(currentCommerceProvider);
            final isComplete = commerce?.isComplete ?? false;
            final cardCs = Theme.of(ctx).colorScheme;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mi Local',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const Gap(8),
                Card(
                  elevation: 0,
                  color: isComplete
                      ? cardCs.surfaceContainerLow
                      : cardCs.tertiaryContainer.withAlpha(80),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isComplete
                          ? cardCs.outlineVariant
                          : cardCs.tertiary.withAlpha(100),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    leading: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: cardCs.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.store_rounded,
                            color: cardCs.primary,
                            size: 22,
                          ),
                        ),
                        if (!isComplete)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: cardCs.error,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: cardCs.surface, width: 1.5),
                              ),
                            ),
                          ),
                      ],
                    ),
                    title: const Text(
                      'Configurar Comercio',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      commerce == null
                          ? 'Agrega los datos de tu local'
                          : isComplete
                              ? 'Perfil completo Ô£ô'
                              : 'Perfil incompleto ÔÇö completa tu informaci├│n',
                      style: TextStyle(
                        color: !isComplete && commerce != null
                            ? cardCs.error
                            : null,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(
                      AppRoutes.registerCommerce,
                      extra: commerce,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const Gap(24),

        // Account Settings
        const Text(
          'Cuenta',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const Gap(8),
        Card(
          elevation: 0,
          color: cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Editar Perfil'),
                subtitle: const Text('Nombre y foto de perfil'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(AppRoutes.editProfile),
              ),
              const Divider(height: 1),
              Consumer(
                builder: (ctx, cRef, _) {
                  final unread = cRef.watch(unreadCommerceNotificationsCountProvider);
                  return ListTile(
                    leading: const Icon(Icons.notifications_rounded),
                    title: const Text('Actividad del Local'),
                    subtitle: const Text('Escaneos y canjes de clientes'),
                    trailing: unread > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: cs.error,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$unread',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.commerceNotifications),
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.card_giftcard_rounded),
                title: const Text('Regalos Sorpresa'),
                subtitle: const Text('Configurar premios aleatorios'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(AppRoutes.surpriseGifts),
              ),
            ],
          ),
        ),
        const Gap(24),

        // Danger Zone
        const Text(
          'Zona de Peligro',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
        ),
        const Gap(8),
        Card(
          elevation: 0,
          color: cs.errorContainer.withAlpha(60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cs.error.withAlpha(80)),
          ),
          child: ListTile(
            leading: Icon(Icons.delete_forever_rounded, color: cs.error),
            title: Text(
              'Eliminar Cuenta',
              style: TextStyle(color: cs.error, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Esta acci├│n es permanente e irreversible.'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showDeleteAccountDialog(context, ref, cs),
          ),
        ),
        const Gap(32),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: cs.errorContainer,
            foregroundColor: cs.onErrorContainer,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: const Text(
            'Cerrar Sesi├│n',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          onPressed: () => ref.read(authProvider.notifier).signOut(),
        ),
      ],
    );
  }

  void _showDeleteAccountDialog(
      BuildContext context, WidgetRef ref, ColorScheme cs) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _DeleteAccountDialog(
        colorScheme: cs,
        onConfirm: () async {
          Navigator.pop(ctx);
          try {
            await ref.read(authProvider.notifier).deleteAccount();
          } on Exception catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    e.toString().contains('requires-recent-login')
                        ? 'Por seguridad, cierra sesi├│n y vuelve a entrar antes de eliminar tu cuenta.'
                        : 'Error al eliminar: $e',
                  ),
                  backgroundColor: cs.error,
                ),
              );
            }
          }
        },
      ),
    );
  }
}

// ÔöÇÔöÇ Client Account Screen ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _ClientAccountScreen extends ConsumerStatefulWidget {
  const _ClientAccountScreen({required this.user});
  final AppUser user;

  @override
  ConsumerState<_ClientAccountScreen> createState() =>
      _ClientAccountScreenState();
}

class _ClientAccountScreenState extends ConsumerState<_ClientAccountScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Cuenta'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person_rounded), text: 'Perfil'),
            Tab(icon: Icon(Icons.settings_rounded), text: 'Config'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ClientProfileView(user: widget.user),
          _ClientSettingsView(user: widget.user),
        ],
      ),
    );
  }
}

// ÔöÇÔöÇ Client Profile View ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _ClientProfileView extends ConsumerWidget {
  const _ClientProfileView({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final clientAsync = ref.watch(currentClientProvider);
    final txAsync = ref.watch(clientTransactionsProvider);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _UserHeader(user: user),
        const Gap(24),
        clientAsync.when(
          loading: () => const AppLoadingIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (client) {
            if (client == null) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlobalLevelCard(client: client, isCompact: false),
                const Gap(32),
                Text('Actividad', style: textTheme.titleMedium),
                const Gap(12),
                txAsync.when(
                  loading: () => const AppLoadingIndicator(),
                  error: (e, _) => Text('Error: $e'),
                  data: (txs) {
                    final stamps = txs
                        .where((t) => t.type == TransactionType.earn)
                        .length;
                    final redeems = txs
                        .where((t) => t.type == TransactionType.redeem)
                        .length;
                    return Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            label: 'Sellos',
                            value: '$stamps',
                            icon: Icons.star_rounded,
                            color: colorScheme.primaryContainer,
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: _StatCard(
                            label: 'Canjes',
                            value: '$redeems',
                            icon: Icons.card_giftcard_rounded,
                            color: colorScheme.secondaryContainer,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const Gap(24),
                _GiftsEntry(colorScheme: colorScheme, textTheme: textTheme),
              ],
            );
          },
        ),
      ],
    );
  }
}

// ÔöÇÔöÇ Gifts Entry Card ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _GiftsEntry extends ConsumerWidget {
  const _GiftsEntry({
    required this.colorScheme,
    required this.textTheme,
  });
  final ColorScheme colorScheme;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final giftsAsync = ref.watch(clientGiftsProvider);
    final activeCount = giftsAsync.asData?.value
            .where((g) => !g.isExpired)
            .length ??
        0;

    return GestureDetector(
      onTap: () => context.push(AppRoutes.clientGifts),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colorScheme.primaryContainer,
              colorScheme.secondaryContainer,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surface.withAlpha(100),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.card_giftcard_rounded,
                color: colorScheme.primary,
                size: 26,
              ),
            ),
            const Gap(16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mis Regalos Sorpresa',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const Gap(2),
                  Text(
                    activeCount == 0
                        ? 'No tienes regalos activos a├║n'
                        : '$activeCount regalo${activeCount == 1 ? '' : 's'} pendiente${activeCount == 1 ? '' : 's'}',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onPrimaryContainer.withAlpha(180),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: colorScheme.onPrimaryContainer,
            ),
          ],
        ),
      ),
    );
  }
}

// ÔöÇÔöÇ Client Settings View ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _ClientSettingsView extends ConsumerWidget {
  const _ClientSettingsView({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = ref.watch(themeProvider) == ThemeMode.dark;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Account Settings
        const Text(
          'Cuenta',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const Gap(8),
        Card(
          elevation: 0,
          color: colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Editar Perfil'),
                subtitle: const Text('Nombre y foto de perfil'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(AppRoutes.editProfile),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.security_rounded),
                title: const Text('Cambiar Contrase├▒a'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {},
              ),
            ],
          ),
        ),
        const Gap(24),

        // Appearance
        const Text(
          'Apariencia',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const Gap(8),
        Card(
          elevation: 0,
          color: colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: SwitchListTile(
            secondary: Icon(
              isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            ),
            title: const Text('Modo Oscuro'),
            value: isDark,
            onChanged: (_) => ref.read(themeProvider.notifier).toggle(),
          ),
        ),
        const Gap(24),

        // Danger Zone
        const Text(
          'Zona de Peligro',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
        ),
        const Gap(8),
        Card(
          elevation: 0,
          color: colorScheme.errorContainer.withAlpha(60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.error.withAlpha(80)),
          ),
          child: ListTile(
            leading:
                Icon(Icons.delete_forever_rounded, color: colorScheme.error),
            title: Text(
              'Eliminar Cuenta',
              style: TextStyle(
                color: colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: const Text('Esta acci├│n es permanente e irreversible.'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showDeleteAccountDialog(context, ref),
          ),
        ),
        const Gap(32),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.errorContainer,
            foregroundColor: colorScheme.onErrorContainer,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: const Text(
            'Cerrar Sesi├│n',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          onPressed: () => ref.read(authProvider.notifier).signOut(),
        ),
      ],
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
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    e.toString().contains('requires-recent-login')
                        ? 'Por seguridad, cierra sesi├│n y vuelve a entrar antes de eliminar tu cuenta.'
                        : 'Error al eliminar: $e',
                  ),
                  backgroundColor: colorScheme.error,
                ),
              );
            }
          }
        },
      ),
    );
  }
}

// ÔöÇÔöÇ Stat Card ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _StatCard extends StatelessWidget {
  const _StatCard({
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
    return Card(
      elevation: 0,
      color: color,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22),
            const Gap(8),
            Text(
              value,
              style: Theme.of(context)
                  .textTheme
                  .headlineLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

// ÔöÇÔöÇ Delete Account Dialog ÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇÔöÇ

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({
    required this.colorScheme,
    required this.onConfirm,
  });
  final ColorScheme colorScheme;
  final VoidCallback onConfirm;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();
  bool _canDelete = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() {
        _canDelete = _controller.text.trim().toUpperCase() == 'ELIMINAR';
      });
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: cs.error),
          const SizedBox(width: 8),
          const Text('┬┐Eliminar cuenta?'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Esta acci├│n es permanente. Se borrar├ín todos tus datos, puntos y beneficios acumulados.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.errorContainer.withAlpha(60),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.error.withAlpha(80)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Para confirmar, escribe:',
                    style: TextStyle(
                      color: cs.onSurface.withAlpha(140),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ELIMINAR',
                    style: TextStyle(
                      color: cs.error,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                hintText: 'Escribe "ELIMINAR"',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: cs.surfaceContainerLow,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor:
                _canDelete ? cs.error : cs.onSurface.withAlpha(30),
            foregroundColor:
                _canDelete ? cs.onError : cs.onSurface.withAlpha(80),
          ),
          onPressed: _canDelete ? widget.onConfirm : null,
          child: const Text(
            'Eliminar mi cuenta',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

// End of file
