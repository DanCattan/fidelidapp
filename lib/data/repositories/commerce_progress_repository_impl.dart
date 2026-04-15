// lib/data/repositories/commerce_progress_repository_impl.dart
// ─────────────────────────────────────────────────────────────────────────────
// Firebase implementation for the gamification repository.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/data/models/commerce_progress_dto.dart';
import 'package:fidelidapp/domain/entities/commerce_progress.dart';
import 'package:fidelidapp/domain/repositories/commerce_progress_repository.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Implementation of [CommerceProgressRepository] using Firebase Firestore.
@LazySingleton(as: CommerceProgressRepository)
class CommerceProgressRepositoryImpl implements CommerceProgressRepository {
  /// Creates the repository given an injected [FirebaseFirestore] instance.
  CommerceProgressRepositoryImpl(this._firestore);

  final FirebaseFirestore _firestore;

  /// Helper to get a stable deterministic document ID: "client_commerce"
  String _docId(String clientId, String commerceId) =>
      '${clientId}_$commerceId';

  @override
  Future<Either<Failure, CommerceProgress>> getProgress({
    required String clientId,
    required String commerceId,
  }) async {
    try {
      final docRef = _firestore
          .collection('client_commerce_progress')
          .doc(_docId(clientId, commerceId));

      final docRes = await docRef.get();

      if (docRes.exists && docRes.data() != null) {
        final dto = CommerceProgressDto.fromJson(docRes.data()!);
        return right(dto.toEntity());
      } else {
        // Return a fresh zero-progress entity if they never visited this commerce
        final fresh = CommerceProgress(
          clientId: clientId,
          commerceId: commerceId,
        );
        return right(fresh);
      }
    } catch (e, _) {
      AppLogger.e(
        'CommerceProgressRepo',
        'Error fetching commerce progress: $e',
      );
      return left(ServerFailure('Failed to load progress: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> updateProgress(
    CommerceProgress progress,
  ) async {
    try {
      final dto = CommerceProgressDto.fromEntity(progress);

      await _firestore
          .collection('client_commerce_progress')
          .doc(_docId(progress.clientId, progress.commerceId))
          .set(dto.toJson(), SetOptions(merge: true));

      AppLogger.i(
        'CommerceProgressRepo',
        'Progress saved for ${progress.clientId} @ ${progress.commerceId}',
      );
      return right(null);
    } catch (e, _) {
      AppLogger.e(
        'CommerceProgressRepo',
        'Error updating commerce progress: $e',
      );
      return left(ServerFailure('Failed to update progress: $e'));
    }
  }
}
