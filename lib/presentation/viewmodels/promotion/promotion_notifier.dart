// lib/presentation/viewmodels/promotion/promotion_notifier.dart

import 'package:fidelidapp/domain/entities/promotion.dart';
import 'package:fidelidapp/presentation/viewmodels/promotion/promotion_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'promotion_notifier.g.dart';

@riverpod
class PromotionNotifier extends _$PromotionNotifier {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> createPromotion(Promotion promotion) async {
    state = const AsyncLoading();
    try {
      await ref.read(promotionRepositoryProvider).createPromotion(promotion);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> deletePromotion(String id) async {
    state = const AsyncLoading();
    try {
      await ref.read(promotionRepositoryProvider).deletePromotion(id);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> togglePromotionStatus(String id, bool isActive) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(promotionRepositoryProvider)
          .togglePromotionStatus(id, isActive);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}
