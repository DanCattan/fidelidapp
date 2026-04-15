// lib/presentation/screens/splash/splash_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// The Splash screen runs while the auth state stream emits its first value.
// It shows the animated brand logo and then navigates based on auth state.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Animated splash screen. Redirects to home or login once auth resolves.
class SplashScreen extends ConsumerStatefulWidget {
  /// Creates [SplashScreen].
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();
    _scheduleNavigation();
  }

  Future<void> _scheduleNavigation() async {
    // Keep splash visible for at least 1.8s for brand perception.
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final hasSeenOnboarding = prefs.getBool('onboarding_done') ?? false;

    if (!hasSeenOnboarding) {
      if (mounted) context.go(AppRoutes.onboarding);
      return;
    }

    final authState = ref.read(authProvider);
    authState.when(
      data: (user) => user != null
          ? context.go(user.isCommerce ? AppRoutes.dashboard : AppRoutes.home)
          : context.go(AppRoutes.login),
      loading: () => context.go(AppRoutes.login),
      error: (_, __) => context.go(AppRoutes.login),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.primary,
      body: Center(
        child: FadeTransition(
          opacity: _fadeIn,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 32,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.loyalty_rounded,
                  size: 56,
                  color: AppColors.seed,
                ),
              ),
              const Gap(24),
              Text(
                'FidelidApp',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
              const Gap(8),
              Text(
                'Tu programa de lealtad inteligente',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const Gap(48),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
