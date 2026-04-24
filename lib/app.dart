// lib/app.dart
// ─────────────────────────────────────────────────────────────────────────────
// Root MaterialApp.router widget.
// Wires together the theme system and go_router provider.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/core/theme/app_theme.dart';
import 'package:fidelidapp/presentation/viewmodels/animation/animation_observer.dart';
import 'package:fidelidapp/presentation/viewmodels/settings/theme_notifier.dart';
import 'package:fidelidapp/presentation/widgets/animation_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The root widget of FidelidApp.
///
/// Uses [MaterialApp.router] to delegate navigation entirely to [GoRouter].
/// Theme selection (light/dark) is driven by [themeProvider].
class FidelidApp extends ConsumerWidget {
  /// Creates [FidelidApp].
  const FidelidApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeProvider);

    // Initialize the background animation observer
    ref.watch(animationObserverProvider);

    return MaterialApp.router(
      title: 'FidelidApp',
      debugShowCheckedModeBanner: false,
      // ── Theme ───────────────────────────────────────────────────────────
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      // Default color to prevent white-flash before theme applies
      color: Colors.indigo, 
      // ── Router ──────────────────────────────────────────────────────────
      routerConfig: router,
      // ── Accessibility ───────────────────────────────────────────────────
      builder: (context, child) {
        // SAFETY: If child is null (router transition), show a brand-colored background
        // instead of allowing the app to crash or show white.
        if (child == null) {
          return const Scaffold(
            backgroundColor: Color(0xFF3F51B5), // Brand Indigo
            body: Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }
        
        return AnimationOverlay(
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(
                MediaQuery.of(context).textScaler.scale(1.0).clamp(1.0, 1.4),
              ),
            ),
            child: child,
          ),
        );
      },
    );
  }
}
