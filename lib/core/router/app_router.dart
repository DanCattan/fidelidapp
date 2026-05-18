import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/entities/promotion.dart';
import 'package:fidelidapp/presentation/screens/account/account_screen.dart';
import 'package:fidelidapp/presentation/screens/account/edit_profile_screen.dart';
import 'package:fidelidapp/presentation/screens/auth/login_screen.dart';
import 'package:fidelidapp/presentation/screens/auth/register_screen.dart';
import 'package:fidelidapp/presentation/screens/client/client_gifts_screen.dart';
import 'package:fidelidapp/presentation/screens/client/client_qr_screen.dart';
import 'package:fidelidapp/presentation/screens/client/landmark_detail_screen.dart';
import 'package:fidelidapp/presentation/screens/client/rutas_screen.dart';
import 'package:fidelidapp/presentation/screens/commerce/commerce_clients_screen.dart';
import 'package:fidelidapp/presentation/screens/commerce/commerce_detail_screen.dart';
import 'package:fidelidapp/presentation/screens/commerce/commerce_notifications_screen.dart';
import 'package:fidelidapp/presentation/screens/commerce/commerce_performance_screen.dart';
import 'package:fidelidapp/presentation/screens/commerce/commerce_scanner_screen.dart';
import 'package:fidelidapp/presentation/screens/commerce/loyalty_config_screen.dart';
import 'package:fidelidapp/presentation/screens/commerce/register_commerce_screen.dart';
import 'package:fidelidapp/presentation/screens/commerce/surprise_gift_config_screen.dart';
import 'package:fidelidapp/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:fidelidapp/presentation/screens/favorites/favorites_screen.dart';
import 'package:fidelidapp/presentation/screens/history/advanced_history_screen.dart';
import 'package:fidelidapp/presentation/screens/home/home_screen.dart';
import 'package:fidelidapp/presentation/screens/notifications/notifications_screen.dart';
import 'package:fidelidapp/presentation/screens/onboarding/client_setup_screen.dart';
import 'package:fidelidapp/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:fidelidapp/presentation/screens/products/product_management_screen.dart';
import 'package:fidelidapp/presentation/screens/promotion/edit_promotion_screen.dart';
import 'package:fidelidapp/presentation/screens/promotion/promotions_screen.dart';
import 'package:fidelidapp/presentation/screens/settings/settings_screen.dart';
import 'package:fidelidapp/presentation/screens/shell/main_shell_screen.dart';
import 'package:fidelidapp/presentation/screens/splash/splash_screen.dart';
import 'package:fidelidapp/presentation/screens/subscription/subscription_expired_screen.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String home = '/main';
  static const String dashboard = '/main';
  static const String scanner = '/action';
  static const String qr = '/action';
  static const String history = '/list';
  static const String clients = '/list';
  static const String reports = '/performance';
  static const String products = '/inventory';
  static const String favorites = '/inventory';
  static const String account = '/account';
  static const String editProfile = '/account/edit-profile';
  static const String notifications = '/notifications';
  static const String settings = '/settings';
  static const String subscriptionExpired = '/subscription/expired';
  static const String createProgram = '/create-program';
  static const String editProgram = '/edit-program';
  static const String commerceDetail = '/commerce-detail';
  static const String rutas = '/rutas';
  static const String landmarkDetail = '/landmark-detail';
  static const String clientGifts = '/client-gifts';
  static const String promotions = '/promotions';
  static const String editPromotion = '/promotions/edit';
  static const String surpriseGifts = '/surprise-gifts';
  static const String commerceNotifications = '/commerce-notifications';
  static const String registerCommerce = '/register-commerce';
  static const String clientSetup = '/onboarding/client-setup';
  static const String commerceSetup = '/onboarding/commerce-setup';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();

@riverpod
GoRouter appRouter(Ref ref) {
  debugPrint('--- ROUTER: Building GoRouter instance ---');
  // Temporary: watch authProvider directly for debugging simple reactivity
  final authState = ref.watch(authProvider);
  final user = authState.value;
  final isAuthenticated = user != null;

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true,
    redirect: (context, state) {
      debugPrint('--- ROUTER REDIRECT: ${state.matchedLocation} ---');
      debugPrint('--- ROUTER REDIRECT: Auth: $isAuthenticated, Loading: ${authState.isLoading} ---');

      final isSplash = state.matchedLocation == AppRoutes.splash;
      
      final isAuthRoute =
          state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.register;
          
      final isOnboardingRoute = state.matchedLocation == AppRoutes.onboarding;
          
      final isPublicRoute = isAuthRoute || 
          isOnboardingRoute || 
          state.matchedLocation == AppRoutes.registerCommerce;

      final isOnboardingSetup = 
          state.matchedLocation == AppRoutes.clientSetup ||
          state.matchedLocation == AppRoutes.commerceSetup ||
          state.matchedLocation == AppRoutes.registerCommerce;

      if (isSplash) {
        if (authState.isLoading) {
          debugPrint('--- ROUTER REDIRECT: Staying on Splash (Loading auth) ---');
          return null;
        }
        debugPrint('--- ROUTER REDIRECT: On Splash but auth finished. Waiting for SplashScreen to navigate. ---');
        return null;
      }

      if (authState.isLoading && !isPublicRoute) {
        debugPrint('--- ROUTER REDIRECT: Auth is loading, staying put on ${state.matchedLocation} ---');
        return null;
      }

      if (!isAuthenticated && !isPublicRoute) {
        debugPrint('--- ROUTER REDIRECT: Unauthorized! Moving to LOGIN ---');
        return AppRoutes.login;
      }
      
      if (isAuthenticated) {
        final isProfileIncomplete = user.displayName.isEmpty == true;

        if (isProfileIncomplete && !isOnboardingSetup && !isAuthRoute && !isOnboardingRoute) {
          debugPrint('--- ROUTER REDIRECT: Profile incomplete, moving to Onboarding Setup ---');
          return user.isCommerce == true ? AppRoutes.commerceSetup : AppRoutes.clientSetup;
        }

        if (!user.isCommerce && 
            !user.hasCompletedOnboarding && 
            !isOnboardingRoute && 
            !isOnboardingSetup &&
            !isAuthRoute) {
          debugPrint('--- ROUTER REDIRECT: Onboarding not completed. Moving to ONBOARDING ---');
          return AppRoutes.onboarding;
        }

        // Only redirect authenticated users to HOME if they are on LOGIN or REGISTER
        if (isAuthRoute) {
          debugPrint('--- ROUTER REDIRECT: Already authenticated on Login/Register, moving to HOME ---');
          return AppRoutes.home;
        }
      }
      
      debugPrint('--- ROUTER REDIRECT: No redirect needed for ${state.matchedLocation} ---');
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: AppRoutes.onboarding, builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: AppRoutes.clientSetup, builder: (_, __) => const ClientSetupScreen()),
      GoRoute(path: AppRoutes.commerceSetup, builder: (_, __) => const RegisterCommerceScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (_, __) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.subscriptionExpired,
        builder: (_, __) => const SubscriptionExpiredScreen(),
      ),
      GoRoute(
        path: AppRoutes.rutas,
        builder: (_, __) => const RutasScreen(),
      ),
      GoRoute(
        path: AppRoutes.clientGifts,
        builder: (_, __) => const ClientGiftsScreen(),
      ),
      GoRoute(
        path: AppRoutes.promotions,
        builder: (context, state) => const PromotionsScreen(),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (context, state) {
              final promotion = state.extra as Promotion?;
              return EditPromotionScreen(promotion: promotion);
            },
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.editProgram,
        builder: (context, state) {
          final program = state.extra as LoyaltyProgram;
          return LoyaltyConfigScreen(program: program);
        },
      ),
      GoRoute(
        path: AppRoutes.createProgram,
        builder: (context, state) {
          final commerceId = ref.read(authProvider).value?.id ?? '';
          return LoyaltyConfigScreen(
            program: LoyaltyProgram(
              id: '',
              commerceId: commerceId,
              name: '',
              description: '',
              pointsPerUnit: 1,
              rewards: [],
              isActive: true,
              createdAt: DateTime.now(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.surpriseGifts,
        builder: (context, state) => const SurpriseGiftConfigScreen(),
      ),
      GoRoute(
        path: AppRoutes.commerceNotifications,
        builder: (context, state) => const CommerceNotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.registerCommerce,
        builder: (context, state) {
          final existing = state.extra as Commerce?;
          return RegisterCommerceScreen(commerceToEdit: existing);
        },
      ),
      GoRoute(
        path: AppRoutes.commerceDetail,
        builder: (context, state) {
          final commerce = state.extra as Commerce;
          return CommerceDetailScreen(commerce: commerce);
        },
      ),
      GoRoute(
        path: AppRoutes.landmarkDetail,
        pageBuilder: (context, state) {
          final landmark = state.extra as Map<String, dynamic>;
          return CustomTransitionPage(
            key: state.pageKey,
            opaque: false,
            barrierColor: Colors.black45,
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            child: LandmarkDetailScreen(landmark: landmark),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Dashboard (Role-aware)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/main',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          // Branch 1: Scan (Commerce) or QR (Client)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/action',
                builder: (context, state) {
                   final isCommerce = ref.watch(authProvider).value?.isCommerce == true;
                   final commerceId = state.uri.queryParameters['commerceId'];
                   return isCommerce ? const CommerceScannerScreen() : ClientQrScreen(commerceId: commerceId);
                },
              ),
            ],
          ),
          // Branch 2: Clientes (Commerce) or History (Client)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/list',
                builder: (context, state) {
                   final isCommerce = ref.watch(authProvider).value?.isCommerce == true;
                   return isCommerce ? const CommerceClientsScreen() : const AdvancedHistoryScreen();
                },
              ),
            ],
          ),
          // Branch 3: Activity/Reportes (Commerce)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/performance',
                builder: (context, state) {
                   final isCommerce = ref.watch(authProvider).value?.isCommerce == true;
                   return isCommerce ? const CommercePerformanceScreen() : const DashboardScreen();
                },
              ),
            ],
          ),
          // Branch 4: Products (Commerce) or Favorites (Client)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/inventory',
                builder: (context, state) {
                   final isCommerce = ref.watch(authProvider).value?.isCommerce == true;
                   return isCommerce ? const ProductManagementScreen() : const FavoritesScreen();
                },
              ),
            ],
          ),
          // Branch 5: Profile (Both)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                builder: (_, __) => const AccountScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
