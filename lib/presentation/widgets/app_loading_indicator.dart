// lib/presentation/widgets/app_loading_indicator.dart
// Full-screen shimmer placeholder shown during data loading.
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// A shimmer loading placeholder.
///
/// Use for list skeletons, card placeholders, and full-screen loads.
class AppLoadingIndicator extends StatelessWidget {
  /// Creates [AppLoadingIndicator].
  const AppLoadingIndicator({super.key, this.height, this.width});

  /// Optional height constraint.
  final double? height;

  /// Optional width constraint.
  final double? width;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Shimmer.fromColors(
      baseColor: colorScheme.surfaceContainerHighest,
      highlightColor: colorScheme.surfaceContainerLow,
      child: Container(
        // Explicitly bounding the shimmer box to prevent RenderBox exceptions
        height: height ?? 100,
        width: width ?? double.infinity,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

/// Full-screen centered loader with brand spinner.
class AppFullScreenLoader extends StatelessWidget {
  /// Creates [AppFullScreenLoader].
  const AppFullScreenLoader({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator.adaptive()));
}
