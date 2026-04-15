// lib/presentation/screens/shell/main_shell_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Shell container for the BottomNavigationBar using StatefulShellRoute.
// Adapts the tabs based on the user role (commerce vs client).
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    final user = authState.asData?.value;
    final isCommerce = user?.isCommerce ?? false;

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
        : const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.qr_code_outlined),
              selectedIcon: Icon(Icons.qr_code),
              label: 'Mi Código',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Historial',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(Icons.favorite_rounded),
              label: 'Favoritos',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ];

    // Branch Mapping: Client skips index 3 (/activity)
    int mapBranchToIndex(int branch) {
      if (isCommerce) {
        if (branch == 4) return 0; // Skip index 4 (Products)
        if (branch >= 5) return branch - 1;
        return branch;
      }
      if (branch >= 4) return branch - 1;
      if (branch == 3) return 0; // Should not happen for client
      return branch;
    }

    int mapIndexToBranch(int index) {
      if (isCommerce) {
        // Since we removed 'Productos' (index 4), 
        // if index is 4 (Perfil), it should point to branch 5.
        if (index >= 4) return index + 1;
        return index;
      }
      if (index >= 3) return index + 1;
      return index;
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: mapBranchToIndex(navigationShell.currentIndex),
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            mapIndexToBranch(index),
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: tabs,
      ),
    );
  }
}
