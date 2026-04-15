// lib/presentation/viewmodels/promotion/promotion_providers.dart

import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/domain/entities/promotion.dart';
import 'package:fidelidapp/domain/repositories/i_promotion_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'promotion_providers.g.dart';

@riverpod
IPromotionRepository promotionRepository(Ref ref) {
  return getIt<IPromotionRepository>();
}

@riverpod
Stream<List<Promotion>> commercePromotions(Ref ref, String commerceId) {
  return ref.watch(promotionRepositoryProvider).watchPromotions(commerceId);
}

@riverpod
Future<List<Promotion>> nearbyPromotions(
  Ref ref, {
  required double lat,
  required double lng,
  double radiusKm = 5.0,
}) {
  return ref
      .watch(promotionRepositoryProvider)
      .getNearbyPromotions(lat, lng, radiusKm);
}
