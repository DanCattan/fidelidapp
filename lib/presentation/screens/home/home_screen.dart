// lib/presentation/screens/home/home_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Home screen. Routes to the Commerce Dashboard or the Client commerce list
// based on the authenticated user role.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/core/services/location_service.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/domain/entities/client.dart';
import 'package:fidelidapp/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:fidelidapp/presentation/screens/notifications/notifications_screen.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/client/client_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/gamification/gamification_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/notification/notification_notifier.dart';
import 'package:fidelidapp/presentation/widgets/achievements_modal.dart';
import 'package:fidelidapp/presentation/widgets/conquest_stats_modal.dart';
import 'package:fidelidapp/presentation/widgets/gamified_commerce_card.dart';
import 'package:fidelidapp/presentation/widgets/global_level_card.dart';
import 'package:fidelidapp/presentation/widgets/rank_up_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

part 'home_screen.g.dart';

// Search state provider for local filtering
@riverpod
class HomeSearchQuery extends _$HomeSearchQuery {
  @override
  String build() => '';
  
  void update(String query) => state = query;
  void clear() => state = '';
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;

    // Route Commerce users to their Analytics Dashboard
    if (user?.isCommerce == true) {
      return const DashboardScreen();
    }

    final locationAsync = ref.watch(userLocationProvider);
    final clientAsync = ref.watch(currentClientProvider);
    final theme = Theme.of(context);

    // Get client if available
    final client = clientAsync.value;

    ref.listen<AsyncValue<Client?>>(currentClientProvider, (previous, next) {
      final newClient = next.value;
      if (newClient != null && newClient.lastSeenTier != newClient.tier.value) {
        // Debounce to ensure widget tree is built before showing dialog
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          showRankUpOverlay(context, newClient.tier, () async {
            // Update Firestore so it doesn't show again
            try {
              final firestore = getIt<FirebaseFirestore>();
              await firestore.collection('clients').doc(newClient.id).update({
                'last_seen_tier': newClient.tier.value,
              });
            } on Exception catch (e) {
              debugPrint('Error updating lastSeenTier: $e');
            }
          });
        });
      }
    });

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          // Elegant Header
          SliverAppBar.large(
            floating: false,
            pinned: true,
            title: const Text('Descubre'),
            actions: [
              TextButton.icon(
                onPressed: () => context.push('/rutas'),
                icon: const Icon(Icons.map_rounded, size: 18),
                label: const Text(
                  'Rutas',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.primary,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.info_outline_rounded),
                tooltip: 'Cómo ganar puntos',
                onPressed: () => _showPointsInfo(context),
              ),
              IconButton(
                icon: const Icon(Icons.workspace_premium),
                color: Colors.amber.shade600,
                tooltip: 'Mis Medallas',
                onPressed: () {
                  if (client != null) showAchievementsModal(context, client);
                },
              ),
              if (client != null)
                IconButton(
                  icon: const Icon(Icons.explore_rounded),
                  color: AppColors.accent,
                  tooltip: 'Ruta del Cazador',
                  onPressed: () {
                    showConquestStatsModal(context, client);
                  },
                ),
              _buildNotificationIcon(context, ref),
            ],
          ),

          // Elegant Header Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '¡Hola!',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onSurface,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    'Encuentra tus lugares favoritos',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.outline,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Gap(16),
                  // Premium Search Bar
                  Hero(
                    tag: 'main_search',
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest.withAlpha(100),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant.withAlpha(80),
                        ),
                      ),
                      child: TextField(
                        onChanged: (val) => ref.read(homeSearchQueryProvider.notifier).update(val),
                        decoration: InputDecoration(
                          hintText: 'Buscar comercios...',
                          hintStyle: TextStyle(color: theme.colorScheme.outline),
                          prefixIcon: Icon(Icons.search_rounded, color: theme.colorScheme.primary),
                          suffixIcon: ref.watch(homeSearchQueryProvider).isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 20),
                                onPressed: () => ref.read(homeSearchQueryProvider.notifier).clear(),
                              )
                            : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Geolocation Bar (Always visible or in loading state)
          SliverToBoxAdapter(
            child: locationAsync.when(
              data: (location) => _buildLocationBar(context, ref, location, theme),
              loading: () => _buildLocationBar(
                context,
                ref,
                const UserLocation(latitude: 0, longitude: 0, city: 'Detectando...'),
                theme,
                isLoading: true,
              ),
              error: (err, stack) => _buildLocationBar(
                context,
                ref,
                const UserLocation(
                  latitude: -33.4372,
                  longitude: -70.6506,
                  city: 'Seleccionar Ciudad',
                ),
                theme,
                isError: true,
              ),
            ),
          ),

          // ── Compact Global Level Card (For Clients) ──────────────────────────
          if (user?.isClient == true && client != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: InkWell(
                  onTap: () => _showFullLevelCard(context, client),
                  borderRadius: BorderRadius.circular(24),
                  child: GlobalLevelCard(client: client, isCompact: true),
                ),
              ),
            ),

          locationAsync.when(
            data: (location) => _buildContent(context, ref, location),
            error: (err, stack) => _buildError(context, err), // Show error state for content
            loading: _buildLoadingSkeletons,
          ),
        ],
      ),
      floatingActionButton: _buildWhatsAppSupportButton(context, ref),
    );
  }

  Widget _buildWhatsAppSupportButton(BuildContext context, WidgetRef ref) {
    return FloatingActionButton.extended(
      onPressed: () => _showSupportMenu(context),
      icon: const Icon(Icons.support_agent_rounded),
      label: const Text('Soporte', style: TextStyle(fontWeight: FontWeight.w900)),
      backgroundColor: const Color(0xFF25D366),
      foregroundColor: Colors.white,
      elevation: 6,
    );
  }

  void _showSupportMenu(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurfaceVariant.withAlpha(50),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '¿Cómo te podemos ayudar? ⚡',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'El equipo de soporte de FidelidApp está listo para ayudarte.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
                const SizedBox(height: 24),
                
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF25D366).withAlpha(30),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.chat_rounded, color: Color(0xFF25D366)),
                  ),
                  title: const Text(
                    'Chatear por WhatsApp',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text('Consultas generales y ayuda con la app'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openWhatsApp(
                      phone: '56953901853',
                      message: '¡Hola! Necesito ayuda con la aplicación FidelidApp.',
                    );
                  },
                ),
                const SizedBox(height: 12),
                
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withAlpha(30),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.report_problem_rounded, color: theme.colorScheme.primary),
                  ),
                  title: const Text(
                    'Reportar puntos perdidos',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text('¿No se sumaron tus estampas? Solicítalas aquí.'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showReportPointsForm(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showReportPointsForm(BuildContext context) {
    final theme = Theme.of(context);
    final commerceController = TextEditingController();
    final stampsController = TextEditingController();
    final detailsController = TextEditingController();
    DateTime selectedDate = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurfaceVariant.withAlpha(50),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Reportar Puntos Perdidos 📝',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Completa los datos para generar tu reporte de soporte directo a WhatsApp.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 24),

                    TextField(
                      controller: commerceController,
                      decoration: InputDecoration(
                        labelText: 'Nombre del Local / Comercio',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        prefixIcon: const Icon(Icons.storefront_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: stampsController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Estampas/Puntos Perdidos (Estimados)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        prefixIcon: const Icon(Icons.star_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),

                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now().subtract(const Duration(days: 30)),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() {
                            selectedDate = picked;
                          });
                        }
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.colorScheme.outline.withAlpha(100)),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_month_rounded, color: Colors.grey),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Fecha de Compra: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            Text(
                              'Seleccionar',
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: detailsController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Detalles de la compra',
                        hintText: 'Ej: Compré 2 cafés y el escáner del local falló.',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () {
                          if (commerceController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Por favor, ingresa el nombre del local.')),
                            );
                            return;
                          }
                          
                          Navigator.pop(ctx);
                          final msg = '¡Hola Soporte de FidelidApp!\n\n'
                              'Quiero reportar estampas/puntos perdidos en mi cuenta.\n\n'
                              '🏪 Local: ${commerceController.text.trim()}\n'
                              '📅 Fecha: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}\n'
                              '☕ Estampas estimadas: ${stampsController.text.trim().isEmpty ? "No especificado" : stampsController.text.trim()}\n'
                              '📝 Detalles: ${detailsController.text.trim().isEmpty ? "Sin detalles adicionales" : detailsController.text.trim()}';
                          
                          _openWhatsApp(phone: '56953901853', message: msg);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 2,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.send_rounded),
                            SizedBox(width: 8),
                            Text(
                              'Enviar Reporte por WhatsApp',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openWhatsApp({required String phone, required String message}) async {
    final encodedMsg = Uri.encodeComponent(message);
    final url = 'https://wa.me/$phone?text=$encodedMsg';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      // Fallback
    }
  }

  Widget _buildLocationBar(
    BuildContext context,
    WidgetRef ref,
    UserLocation location,
    ThemeData theme, {
    bool isLoading = false,
    bool isError = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16.0,
        vertical: 8.0,
      ),
      child: InkWell(
        onTap: () => _showLocalitySelector(context, ref, location),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withAlpha(50),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withAlpha(80),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isLoading ? Icons.sync : (isError ? Icons.location_off : Icons.location_on),
                color: isLoading ? theme.colorScheme.primary : (isError ? Colors.red : Colors.blue),
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  location.city,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: isLoading ? theme.colorScheme.outline : null,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withAlpha(20),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Cambiar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const Gap(4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    UserLocation userLoc,
  ) {
    final theme = Theme.of(context);
    final commercesAsync = ref.watch(gamifiedLobbyCommercesProvider);

    return commercesAsync.when(
      data: (commerces) {
        // FILTER by city (Case-insensitive)
        final userCity = userLoc.city.trim().toLowerCase();
        final searchQuery = ref.watch(homeSearchQueryProvider).toLowerCase();

        final filteredByCity = commerces.where((c) {
          final commerceCity = (c.city ?? '').trim().toLowerCase();
          // If the commerce has no city, only show if we are still "Detecting..." 
          // or if the list would otherwise be empty. 
          // But to be strict:
          if (commerceCity.isEmpty) return false; 
          return commerceCity == userCity;
        }).toList();

        final filtered = filteredByCity.where((c) {
          if (searchQuery.isEmpty) return true;
          final name = c.name.toLowerCase();
          final category = c.category.toLowerCase();
          return name.contains(searchQuery) || category.contains(searchQuery);
        }).toList();

        // SORT by distance if possible (Cerca de ti)
        final locationService = ref.read(locationServiceProvider);
        final nearby = [...filtered];
        if (userLoc.latitude != 0 && userLoc.longitude != 0) {
          nearby.sort((a, b) {
            final distA = a.latitude != null && a.longitude != null
                ? locationService.getDistanceInMeters(
                    userLoc.latitude,
                    userLoc.longitude,
                    a.latitude!,
                    a.longitude!,
                  )
                : double.infinity;
            final distB = b.latitude != null && b.longitude != null
                ? locationService.getDistanceInMeters(
                    userLoc.latitude,
                    userLoc.longitude,
                    b.latitude!,
                    b.longitude!,
                  )
                : double.infinity;
            return distA.compareTo(distB);
          });
        }

        final progressAsync = ref.watch(clientProgressStreamProvider);

        return SliverList(
          delegate: SliverChildListDelegate([
            // ── Quick Stats Strip ─────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: _QuickStatPill(
                      icon: Icons.storefront_rounded,
                      label: 'Favoritos',
                      value: progressAsync.hasValue
                          ? '${progressAsync.value!.where((p) => p.hasLiked).length}'
                          : '0',
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const Gap(10),
                  Expanded(
                    child: _QuickStatPill(
                      icon: Icons.card_giftcard_rounded,
                      label: 'Canjes',
                      value: progressAsync.hasValue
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
                      value: progressAsync.hasValue
                          ? '${progressAsync.value!.fold(0, (s, p) => s + p.currentStamps)}'
                          : '0',
                      color: const Color(0xFFFF6D3B),
                    ),
                  ),
                ],
              ),
            ),
            // Localized Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
              child: Row(
                children: [
                  Text(
                    'En ${userLoc.city}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${filtered.length} locales',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40.0),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.storefront_outlined, size: 48, color: theme.colorScheme.outline),
                      const Gap(12),
                      Text(
                        'Aún no hay comercios en esta ciudad.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.outline),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.separated(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                padding: const EdgeInsets.all(16.0),
                itemCount: nearby.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final c = nearby[index];
                  double? distance;
                  if (c.latitude != null && c.longitude != null) {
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
                    onTap: () {
                      context.push(AppRoutes.commerceDetail, extra: c);
                    },
                  );
                },
              ),

            const SizedBox(height: 40),
          ]),
        );
      },
      loading: _buildLoadingSkeletons,
      error: (err, stack) => _buildError(context, err),
    );
  }

  Widget _buildError(BuildContext context, Object err) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_off, size: 60, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                'No pudimos acceder a tu ubicación',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                err.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingSkeletons() {
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(
              height: 280,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        );
      }, childCount: 3),
    );
  }

  Widget _buildNotificationIcon(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return Stack(
      alignment: Alignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_none_rounded),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationsScreen(),
              ),
            );
          },
        ),
        if (unreadCount > 0)
          Positioned(
            right: 12,
            top: 12,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
              child: Text(
                unreadCount > 9 ? '9+' : '$unreadCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  void _showLocalitySelector(
    BuildContext context,
    WidgetRef ref,
    UserLocation currentLoc,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final cities = ref.read(supportedCitiesProvider);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const Gap(12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Gap(24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Icon(Icons.location_on_rounded, color: cs.primary),
                  const Gap(12),
                  Text(
                    '¿Dónde estás?',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const Gap(16),
            ListTile(
              leading: const Icon(Icons.my_location, color: Colors.blue),
              title: const Text(
                'Ubicación Automática',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Detectar mi ciudad actual'),
              onTap: () {
                ref.read(userLocationProvider.notifier).restoreAutomatic();
                Navigator.pop(context);
              },
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: cities.length,
                itemBuilder: (context, index) {
                  final city = cities[index];
                  final isSelected = currentLoc.city == city;
                  return ListTile(
                    title: Text(
                      city,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.w900 : null,
                        color: isSelected ? cs.primary : null,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle, color: cs.primary)
                        : null,
                    onTap: () {
                      ref.read(userLocationProvider.notifier).updateCity(city);
                      Navigator.pop(context);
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

  void _showFullLevelCard(BuildContext context, dynamic client) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            GlobalLevelCard(client: client, isCompact: false),
            const Gap(20),
          ],
        ),
      ),
    );
  }

  void _showPointsInfo(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              '¿Cómo ganar puntos?',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const Gap(8),
            Text(
              'Aumenta tu nivel global y desbloquea beneficios exclusivos.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
            ),
            const Gap(32),
            _buildInfoItem(
              context,
              Icons.qr_code_scanner_rounded,
              'Escanea tu QR',
              'Cada vez que compres en un comercio asociado, muestra tu código QR para acumular puntos.',
              Colors.blue,
            ),
            const Gap(24),
            _buildInfoItem(
              context,
              Icons.auto_awesome_rounded,
              'Sube de Nivel',
              'Al llegar a ciertos puntajes, subirás de categoría: Bronce, Plata, Oro, Platino, Diamante y Leyenda.',
              Colors.amber,
            ),
            const Gap(24),
            _buildInfoItem(
              context,
              Icons.card_giftcard_rounded,
              'Obtén Recompensas',
              'Cada comercio tiene sus propios premios. ¡Úsalos para canjear productos gratis!',
              Colors.green,
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Entendido'),
              ),
            ),
            const Gap(16),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(BuildContext context, IconData icon, String title, String desc, Color color) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withAlpha(30),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const Gap(16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const Gap(4),
              Text(desc, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline)),
            ],
          ),
        ),
      ],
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
      height: 90,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(isDark ? 15 : 10),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border.all(
            color: color.withAlpha(40),
            width: 1,
          ),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withAlpha(isDark ? 25 : 15),
              color.withAlpha(isDark ? 5 : 2),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: color, size: 16),
                  Text(
                    label,
                    style: TextStyle(
                      color: colorScheme.outline,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
