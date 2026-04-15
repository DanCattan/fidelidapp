// lib/presentation/widgets/app_error_widget.dart
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

/// Displays a domain [Failure] message with a retry button.
class AppErrorWidget extends StatelessWidget {
  /// Creates [AppErrorWidget].
  const AppErrorWidget({super.key, required this.message, this.onRetry});

  /// Human-readable error message from the domain Failure.
  final String message;

  /// Optional retry callback. Shows retry button if non-null.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: colorScheme.error,
            ),
            const Gap(16),
            Text(
              '¡Algo salió mal!',
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const Gap(8),
            Text(
              message,
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const Gap(24),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
