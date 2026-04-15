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
      // ── Router ──────────────────────────────────────────────────────────
      routerConfig: router,
      // ── Accessibility ───────────────────────────────────────────────────
      // Allow users with accessibility needs to use larger text.
      builder: (context, child) => AnimationOverlay(
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.of(context).textScaler.scale(1.0).clamp(1.0, 1.4),
            ),
          ),
          child: child!,
        ),
      ),
    );
  }
}
