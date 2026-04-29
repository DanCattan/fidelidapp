// lib/data/repositories/commerce_repository_impl.dart
// ─────────────────────────────────────────────────────────────────────────────
// Firestore implementation of [ICommerceRepository].
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/data/models/commerce_dto.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/subscription_status.dart';
import 'package:fidelidapp/domain/entities/subscription_tier.dart';
import 'package:fidelidapp/domain/repositories/i_commerce_repository.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Firestore implementation of [ICommerceRepository].
@LazySingleton(as: ICommerceRepository)
final class CommerceRepositoryImpl implements ICommerceRepository {
  /// Creates [CommerceRepositoryImpl].
  const CommerceRepositoryImpl(this._firestore);

  final FirebaseFirestore _firestore;

  static const String _tag = 'CommerceRepo';
  static const String _collection = 'commerces';

  @override
  TaskEither<Failure, Commerce> getCommerce(String commerceId) =>
      TaskEither(() async {
        try {
          final doc = await _firestore
              .collection(_collection)
              .doc(commerceId)
              .get(const GetOptions(source: Source.serverAndCache));
          if (!doc.exists || doc.data() == null) {
            return left(const DatabaseFailure('Comercio no encontrado.'));
          }
          return right(_mapDoc(doc));
        } on Exception catch (e, st) {
          AppLogger.e(_tag, 'getCommerce failed', e, st);
          return left(const DatabaseFailure());
        }
      });

  @override
  Stream<Commerce> watchCommerce(String commerceId) => _firestore
      .collection(_collection)
      .doc(commerceId)
      .snapshots()
      .where((doc) => doc.exists)
      .map(_mapDoc);

  @override
  TaskEither<Failure, Commerce> createCommerce(Commerce commerce) =>
      TaskEither(() async {
        try {
          final data = _toMap(commerce);
          await _firestore.collection(_collection).doc(commerce.id).set(data);
          return right(commerce);
        } on Exception catch (e, st) {
          AppLogger.e(_tag, 'createCommerce failed', e, st);
          return left(const DatabaseFailure());
        }
      });

  @override
  TaskEither<Failure, Commerce> updateCommerce(Commerce commerce) =>
      TaskEither(() async {
        try {
          await _firestore
              .collection(_collection)
              .doc(commerce.id)
              .update(_toMap(commerce));
          return right(commerce);
        } on Exception catch (e, st) {
          AppLogger.e(_tag, 'updateCommerce failed', e, st);
          return left(const DatabaseFailure());
        }
      });

  @override
  TaskEither<Failure, Unit> toggleLike(String commerceId, {required bool increment}) =>
      TaskEither(() async {
        try {
          await _firestore.collection(_collection).doc(commerceId).update({
            'likes_count': FieldValue.increment(increment ? 1 : -1),
          });
          return right(unit);
        } on Exception catch (e, st) {
          AppLogger.e(_tag, 'toggleLike failed', e, st);
          return left(const DatabaseFailure());
        }
      });

  Commerce _mapDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final statusStr = data['subscription_status'] as String? ?? 'expired';
    final tierStr = data['subscription_tier'] as String? ?? 'lite';

    DateTime parseDate(dynamic val, {DateTime? fallback}) {
      if (val is Timestamp) return val.toDate();
      if (val is String) {
        return DateTime.tryParse(val) ?? fallback ?? DateTime.now();
      }
      return fallback ?? DateTime.now();
    }

    return Commerce(
      id: doc.id,
      ownerId: data['owner_id'] as String? ?? '',
      name: data['name'] as String? ?? 'Sin Nombre',
      category: data['category'] as String? ?? '',
      description: data['description'] as String?,
      logoUrl: data['logo_url'] as String?,
      bannerUrl: data['banner_url'] as String?,
      address: data['address'] as String?,
      city: data['city'] as String?,
      phone: data['phone'] as String?,
      openingHours: data['opening_hours'] as String?,
      openTime: data['open_time'] as String?,
      closeTime: data['close_time'] as String?,
      menuUrl: data['menu_url'] as String?,
      brandColor: data['brand_color'] as String?,
      instagramUrl: data['instagram_url'] as String?,
      websiteUrl: data['website_url'] as String?,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      rating: (data['rating'] as num?)?.toDouble(),
      cooldownMinutes: (data['cooldown_minutes'] as num?)?.toInt() ?? 0,
      geofenceRadius: data['geofence_radius'] as int? ?? 200,
      geofenceActive: data['geofence_active'] as bool? ?? false,
      acceptsDonations: data['accepts_donations'] as bool? ?? false,
      hasPointsSystem: data['has_points_system'] as bool? ?? true,
      likesCount: data['likes_count'] as int? ?? 0,
      totalCustomers: data['total_customers'] as int? ?? 0,
      totalRedemptions: data['total_redemptions'] as int? ?? 0,
      subscriptionStatus: SubscriptionStatus.fromString(statusStr),
      subscriptionTier: SubscriptionTier.fromString(tierStr),
      subscriptionExpiry: parseDate(
        data['subscription_expiry'],
        fallback: DateTime.now().add(const Duration(days: 365)),
      ),
      createdAt: parseDate(data['created_at']),
      lastLoyaltyUpdate: data['last_loyalty_update'] != null 
          ? parseDate(data['last_loyalty_update']) 
          : null,
    );
  }

  Map<String, dynamic> _toMap(Commerce commerce) {
    final json = CommerceDto.fromEntity(commerce).toJson();
    json.remove('id');
    if (commerce.lastLoyaltyUpdate != null) {
      json['last_loyalty_update'] = Timestamp.fromDate(commerce.lastLoyaltyUpdate!);
    }
    return json;
  }
}
