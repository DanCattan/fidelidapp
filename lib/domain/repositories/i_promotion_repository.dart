// lib/domain/repositories/i_promotion_repository.dart

import 'package:fidelidapp/domain/entities/promotion.dart';

abstract class IPromotionRepository {
  /// Fetches all active promotions for a specific commerce.
  Stream<List<Promotion>> watchPromotions(String commerceId);

  /// Fetches nearby active promotions (proximity-based).
  Future<List<Promotion>> getNearbyPromotions(double lat, double lng, double radiusKm);

  /// Creates a new promotion.
  Future<void> createPromotion(Promotion promotion);

  /// Deletes a promotion.
  Future<void> deletePromotion(String id);

  /// Toggles promotion status.
  Future<void> togglePromotionStatus(String id, bool isActive);
}
