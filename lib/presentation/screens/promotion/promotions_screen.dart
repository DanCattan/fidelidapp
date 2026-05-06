// lib/presentation/screens/promotion/promotions_screen.dart

import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/domain/entities/promotion.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/promotion/promotion_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/promotion/promotion_providers.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class PromotionsScreen extends ConsumerWidget {
  const PromotionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final commerce = ref.watch(currentCommerceProvider);
    if (commerce == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tus Promociones')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Identificando comercio...'),
            ],
          ),
        ),
      );
    }

    final promotionsAsync = ref.watch(commercePromotionsProvider(commerce.id));
    final isPremiumTier = ref.watch(isPremiumProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tus Promociones'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () {
              if (!isPremiumTier) {
                _showPremiumSnackBar(context);
                return;
              }
              context.push(AppRoutes.editPromotion);
            },
          ),
        ],
      ),
      body: promotionsAsync.when(
        data: (promotions) {
          if (promotions.isEmpty) {
            return AppEmptyState(
              icon: Icons.campaign_rounded,
              title: 'No hay promociones',
              message: 'Crea promociones para atraer a más clientes y fidelizarlos.',
              actionLabel: 'Crear Promo',
              onAction: () {
                if (!isPremiumTier) {
                  _showPremiumSnackBar(context);
                  return;
                }
                context.push(AppRoutes.editPromotion);
              },
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: promotions.length,
            itemBuilder: (context, index) {
              final promo = promotions[index];
              return _PromotionCard(promotion: promo);
            },
          );
        },
        loading: () => const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Cargando promociones...'),
            ],
          ),
        ),
        error: (e, _) => AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Error al cargar',
          message: 'No pudimos obtener tus promociones. Revisa tu conexión.',
          actionLabel: 'Reintentar',
          onAction: () => ref.invalidate(commercePromotionsProvider(commerce.id)),
        ),
      ),
    );
  }

  void _showPremiumSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Las Promociones Push son exclusivas para planes PRO.'),
        backgroundColor: Colors.blueAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _PromotionCard extends ConsumerWidget {
  const _PromotionCard({required this.promotion});
  final Promotion promotion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            title: Text(
              promotion.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(promotion.body),
            trailing: Switch(
              value: promotion.isActive,
              onChanged: (val) {
                ref
                    .read(promotionProvider.notifier)
                    .togglePromotionStatus(promotion.id, val);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: promotion.type == PromotionType.broadcast
                        ? Colors.blue.withAlpha(30)
                        : Colors.orange.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    promotion.type == PromotionType.broadcast
                        ? 'PUSH INMEDIATA'
                        : 'PROXIMIDAD',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: promotion.type == PromotionType.broadcast
                          ? Colors.blue
                          : Colors.orange,
                    ),
                  ),
                ),
                Text(
                  'Creado: ${DateFormat('dd/MM/yyyy').format(promotion.createdAt)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red,
                  ),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Eliminar'),
                        content: const Text(
                          '¿Estás seguro de eliminar esta promoción?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancelar'),
                          ),
                          TextButton(
                            onPressed: () {
                              ref
                                  .read(promotionProvider.notifier)
                                  .deletePromotion(promotion.id);
                              Navigator.pop(ctx);
                            },
                            child: const Text(
                              'Eliminar',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
