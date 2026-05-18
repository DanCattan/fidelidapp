// lib/data/repositories/loyalty_program_repository_impl.dart
// ─────────────────────────────────────────────────────────────────────────────
// Firestore implementation of [ILoyaltyProgramRepository].
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/domain/entities/card_customization.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/entities/reward.dart';
import 'package:fidelidapp/domain/repositories/i_loyalty_program_repository.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Firestore implementation of [ILoyaltyProgramRepository].
@LazySingleton(as: ILoyaltyProgramRepository)
final class LoyaltyProgramRepositoryImpl implements ILoyaltyProgramRepository {
  /// Creates [LoyaltyProgramRepositoryImpl].
  const LoyaltyProgramRepositoryImpl(this._firestore);

  final FirebaseFirestore _firestore;

  static const String _tag = 'LoyaltyProgramRepo';
  static const String _collection = 'loyalty_programs';

  @override
  TaskEither<Failure, List<LoyaltyProgram>> getProgramsByCommerce(
    String commerceId,
  ) => TaskEither(() async {
    try {
      final snapshot = await _firestore
          .collection(_collection)
          .where('commerce_id', isEqualTo: commerceId)
          .where('is_active', isEqualTo: true)
          .get(const GetOptions(source: Source.serverAndCache));
      return right(snapshot.docs.map(_mapDoc).toList());
    } on Exception catch (e, st) {
      AppLogger.e(_tag, 'getProgramsByCommerce failed', e, st);
      return left(const DatabaseFailure());
    }
  });

  @override
  TaskEither<Failure, List<LoyaltyProgram>> getActivePrograms() =>
      TaskEither(() async {
        try {
          final snapshot = await _firestore
              .collection(_collection)
              .where('is_active', isEqualTo: true)
              .get(const GetOptions(source: Source.serverAndCache));
          return right(snapshot.docs.map(_mapDoc).toList());
        } on Exception catch (e, st) {
          AppLogger.e(_tag, 'getActivePrograms failed', e, st);
          return left(const DatabaseFailure());
        }
      });

  @override
  TaskEither<Failure, LoyaltyProgram> createProgram(LoyaltyProgram program) =>
      TaskEither(() async {
        try {
          final ref = program.id.isEmpty
              ? _firestore.collection(_collection).doc()
              : _firestore.collection(_collection).doc(program.id);

          final rewardsWithIds = program.rewards.map((r) {
            return r.id.isEmpty
                ? r.copyWith(id: _firestore.collection('dummy').doc().id)
                : r;
          }).toList();

          final programWithId = program.id.isEmpty
              ? program.copyWith(id: ref.id, rewards: rewardsWithIds)
              : program.copyWith(rewards: rewardsWithIds);

          final data = _toMap(programWithId);

          await ref.set(data);

          return right(programWithId);
        } on Exception catch (e, st) {
          AppLogger.e(_tag, 'createProgram failed', e, st);
          return left(const DatabaseFailure());
        }
      });

  @override
  TaskEither<Failure, LoyaltyProgram> updateProgram(LoyaltyProgram program) =>
      TaskEither(() async {
        try {
          final ref = _firestore.collection(_collection).doc(program.id);

          // Generate IDs for new rewards before saving
          final rewardsWithIds = program.rewards.map((r) {
            return r.id.isEmpty
                ? r.copyWith(id: _firestore.collection('dummy').doc().id)
                : r;
          }).toList();

          final programWithUpdatedRewards = program.copyWith(
            rewards: rewardsWithIds,
          );
          final data = _toMap(programWithUpdatedRewards);

          await ref.update(data);

          return right(programWithUpdatedRewards);
        } on Exception catch (e, st) {
          AppLogger.e(_tag, 'updateProgram failed', e, st);
          return left(const DatabaseFailure());
        }
      });

  @override
  TaskEither<Failure, Unit> deactivateProgram(String programId) =>
      TaskEither(() async {
        try {
          await _firestore.collection(_collection).doc(programId).update({
            'is_active': false,
          });
          return right(unit);
        } on Exception catch (e, st) {
          AppLogger.e(_tag, 'deactivateProgram failed', e, st);
          return left(const DatabaseFailure());
        }
      });

  LoyaltyProgram _mapDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final rewardsList = (data['rewards'] as List<dynamic>? ?? []).map((r) {
      final rm = r as Map<String, dynamic>;
      return Reward(
        id: rm['id'] as String? ?? '',
        programId: doc.id,
        name: rm['name'] as String? ?? '',
        description: rm['description'] as String? ?? '',
        pointsCost: (rm['points_cost'] as num?)?.toInt() ?? 0,
        stock: (rm['stock'] as num?)?.toInt() ?? -1,
        isActive: rm['is_active'] as bool? ?? true,
        imageUrl: rm['image_url'] as String?,
      );
    }).toList();

    CardCustomization? customization;
    if (data['customization'] != null) {
      final cMap = data['customization'] as Map<String, dynamic>;
      customization = CardCustomization(
        skinId: cMap['skin_id'] as String?,
        customStampUrl: cMap['custom_stamp_url'] as String?,
        backgroundType: cMap['background_type'] as String?,
        holographicEnabled: cMap['holographic_enabled'] as bool? ?? false,
        auraStyle: cMap['aura_style'] as String? ?? 'solar',
      );
    }

    return LoyaltyProgram(
      id: doc.id,
      commerceId: data['commerce_id'] as String,
      name: data['name'] as String,
      description: data['description'] as String? ?? '',
      pointsPerUnit: (data['points_per_unit'] as num?)?.toInt() ?? 1,
      rewards: rewardsList,
      isActive: data['is_active'] as bool? ?? true,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      logoUrl: data['logo_url'] as String?,
      stampAmount: (data['stamp_amount'] as num?)?.toInt() ?? 10,
      stampIcon: data['stamp_icon'] as String?,
      brandColor: data['brand_color'] as String?,
      customization: customization,
    );
  }

  Map<String, dynamic> _toMap(LoyaltyProgram program) => {
    'commerce_id': program.commerceId,
    'name': program.name,
    'description': program.description,
    'points_per_unit': program.pointsPerUnit,
    'is_active': program.isActive,
    'stamp_amount': program.stampAmount,
    'stamp_icon': program.stampIcon,
    'brand_color': program.brandColor,
    if (program.customization != null)
      'customization': {
        if (program.customization!.skinId != null) 'skin_id': program.customization!.skinId,
        if (program.customization!.customStampUrl != null) 'custom_stamp_url': program.customization!.customStampUrl,
        if (program.customization!.backgroundType != null) 'background_type': program.customization!.backgroundType,
        'holographic_enabled': program.customization!.holographicEnabled,
        'aura_style': program.customization!.auraStyle,
      },
    'created_at': FieldValue.serverTimestamp(),
    'rewards': program.rewards
        .map(
          (r) => {
            'id': r.id,
            'name': r.name,
            'description': r.description,
            'points_cost': r.pointsCost,
            'stock': r.stock,
            'is_active': r.isActive,
            if (r.imageUrl != null) 'image_url': r.imageUrl,
          },
        )
        .toList(),
  };
}
