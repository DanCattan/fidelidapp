// lib/presentation/screens/shell/main_shell_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Shell container for the BottomNavigationBar using StatefulShellRoute.
// Adapts the tabs based on the user role (commerce vs client).
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

/// Main scaffold wrapping the navigation tabs.
class MainShellScreen extends ConsumerWidget {
  /// Creates [MainShellScreen].
  const MainShellScreen({super.key, required this.navigationShell});

  /// The navigation shell managed by go_router.
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.value;
    
    if (user == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppLoadingIndicator(),
              Gap(16),
              Text('Preparando sesión...', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    final isCommerce = user.isCommerce;

    // Commerce tabs: Inicio | Escanear | Reportes | Productos | Perfil
    final tabs = isCommerce
        ? const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.qr_code_scanner_outlined),
              selectedIcon: Icon(Icons.qr_code_scanner),
              label: 'Escanear',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people),
              label: 'Clientes',
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined),
              selectedIcon: Icon(Icons.analytics),
              label: 'Reportes',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ]
        : [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio',
            ),
            const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Historial',
            ),
            NavigationDestination(
              icon: Transform.translate(
                offset: const Offset(0, -12),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.primary.withAlpha(80),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.qr_code, color: Colors.white, size: 30),
                ),
              ),
              selectedIcon: Transform.translate(
                offset: const Offset(0, -12),
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.primary.withAlpha(120),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.qr_code, color: Colors.white, size: 32),
                ),
              ),
              label: '',
            ),
            const NavigationDestination(
              icon: Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(Icons.favorite_rounded),
              label: 'Favoritos',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ];

    // Branch Mapping: Client skips index 3 (/activity)
    int mapBranchToIndex(int branch) {
      if (isCommerce) {
        // Commerce mapping after removing Products (branch 4)
        // 0: Inicio, 1: Escanear, 2: Clientes, 3: Reportes, 5: Perfil
        if (branch == 0) return 0;
        if (branch == 1) return 1;
        if (branch == 2) return 2;
        if (branch == 3) return 3;
        if (branch == 5) return 4;
        return 0;
      }
      
      if (branch == 0) return 0; // Inicio -> Tab 0
      if (branch == 2) return 1; // Historial -> Tab 1
      if (branch == 1) return 2; // Mi Código -> Tab 2
      if (branch == 4) return 3; // Favoritos -> Tab 3
      if (branch == 5) return 4; // Perfil -> Tab 4
      return 0; // Fallback
    }

    int mapIndexToBranch(int index) {
      if (isCommerce) {
        if (index == 0) return 0;
        if (index == 1) return 1;
        if (index == 2) return 2;
        if (index == 3) return 3;
        if (index == 4) return 5; // Perfil was index 5 in shell branches
        return 0;
      }
      
      if (index == 0) return 0; // Tab 0 -> Inicio
      if (index == 1) return 2; // Tab 1 -> Historial
      if (index == 2) return 1; // Tab 2 -> Mi Código
      if (index == 3) return 4; // Tab 3 -> Favoritos
      if (index == 4) return 5; // Tab 4 -> Perfil
      return 0; // Fallback
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: mapBranchToIndex(navigationShell.currentIndex),
        onDestinationSelected: (index) {
          final branch = mapIndexToBranch(index);
          navigationShell.goBranch(
            branch,
            // Force reset for the QR/Scan branch (1) or if tapping the same tab
            initialLocation: branch == 1 || index == mapBranchToIndex(navigationShell.currentIndex),
          );
        },
        destinations: tabs,
      ),
    );
  }
}
