import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/commerce_tier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

class TierBenefitsConfigScreen extends ConsumerStatefulWidget {
  const TierBenefitsConfigScreen({super.key, required this.commerce});

  final Commerce commerce;

  @override
  ConsumerState<TierBenefitsConfigScreen> createState() =>
      _TierBenefitsConfigScreenState();
}

class _TierBenefitsConfigScreenState
    extends ConsumerState<TierBenefitsConfigScreen> {
  final Map<CommerceTier, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    for (final tier in CommerceTier.values) {
      final existingBenefit =
          widget.commerce.gamificationSettings.tierBenefits[tier.value] ?? '';
      _controllers[tier] = TextEditingController(text: existingBenefit);
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final benefits = <String, String>{};
    _controllers.forEach((tier, controller) {
      if (controller.text.trim().isNotEmpty) {
        benefits[tier.value] = controller.text.trim();
      }
    });

    final updatedSettings = widget.commerce.gamificationSettings.copyWith(
      tierBenefits: benefits,
    );

    AppLogger.i('TierBenefitsConfig', 'Saving benefits: $benefits');

    // We assume the commerceNotifier has a method to update gamification settings
    // Or we just update the commerce document directly.
    // Looking at commerce_notifier.dart, I might need to add a method.

    // For now, let's use a generic update method if it exists, or suggest adding it.
    // I'll add a method to CommerceNotifier later if needed.

    try {
      AppLogger.i(
        'TierBenefitsConfig',
        'Calling updateGamificationSettings for ${widget.commerce.id}',
      );
      await ref
          .read(commerceProvider.notifier)
          .updateGamificationSettings(widget.commerce.id, updatedSettings);

      AppLogger.i('TierBenefitsConfig', 'Update successful');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Beneficios actualizados correctamente'),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      AppLogger.e('TierBenefitsConfig', 'Failed to save benefits', e);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Removed unused theme

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurar Beneficios'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text(
              'GUARDAR',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Define los beneficios que verán tus clientes según su nivel. '
              'Esto aparecerá en su Membresía Digital.',
              style: TextStyle(color: Colors.black54),
            ),
            const Gap(24),
            ...CommerceTier.values.map((tier) {
              final color = _getTierColor(tier);
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const Gap(8),
                        Text(
                          tier.label.toUpperCase(),
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const Gap(8),
                    TextField(
                      controller: _controllers[tier],
                      decoration: InputDecoration(
                        hintText: 'Ej: 15% de descuento en café',
                        filled: true,
                        fillColor: color.withValues(alpha: 0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: color.withValues(alpha: 0.2)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: color.withValues(alpha: 0.1)),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Color _getTierColor(CommerceTier tier) {
    switch (tier) {
      case CommerceTier.bronze:
        return const Color(0xFFB87333);
      case CommerceTier.silver:
        return const Color(0xFF90A4AE);
      case CommerceTier.gold:
        return const Color(0xFFFFB300);
      case CommerceTier.diamond:
        return const Color(0xFF9C27B0);
    }
  }
}
