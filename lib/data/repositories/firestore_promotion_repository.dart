import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/data/models/promotion_dto.dart';
import 'package:fidelidapp/domain/entities/promotion.dart';
import 'package:fidelidapp/domain/repositories/i_promotion_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: IPromotionRepository)
class FirestorePromotionRepository implements IPromotionRepository {

  FirestorePromotionRepository(this._firestore);
  final FirebaseFirestore _firestore;

  @override
  Stream<List<Promotion>> watchPromotions(String commerceId) {
    return _firestore
        .collection('promotions')
        .where('commerce_id', isEqualTo: commerceId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => PromotionDto.fromJson({...doc.data(), 'id': doc.id}).toEntity())
          .toList();
      // Manual sort to avoid needing a composite index
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  @override
  Future<List<Promotion>> getNearbyPromotions(double lat, double lng, double radiusKm) async {
    // In a real app with GeoFlutterFire:
    // This would use geohashes to query nearby commerces first, then fetch their active promotions.
    // For now, we fetch all active promotions and we will filter by proximity in Phase 3.
    final snap = await _firestore
        .collection('promotions')
        .where('is_active', isEqualTo: true)
        .where('type', isEqualTo: 'proximity')
        .get();

    return snap.docs
        .map((doc) => PromotionDto.fromJson({...doc.data(), 'id': doc.id}).toEntity())
        .toList();
  }

  @override
  Future<void> createPromotion(Promotion promotion) async {
    final dto = PromotionDto.fromEntity(promotion);
    await _firestore
        .collection('promotions')
        .doc(promotion.id.isEmpty ? null : promotion.id)
        .set(dto.toJson()..remove('id'));
  }

  @override
  Future<void> deletePromotion(String id) async {
    await _firestore.collection('promotions').doc(id).delete();
  }

  @override
  Future<void> togglePromotionStatus(String id, bool isActive) async {
    await _firestore.collection('promotions').doc(id).update({'is_active': isActive});
  }
}
