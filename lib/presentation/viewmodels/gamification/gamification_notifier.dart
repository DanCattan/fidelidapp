// lib/presentation/viewmodels/gamification/gamification_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Combines active Commerces with the Client's specific gamification Progress.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/data/models/commerce_progress_dto.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/commerce_progress.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'gamification_notifier.g.dart';

/// Watches all commerce–progress documents tied to the current logged-in user.
/// Emits a new list whenever Firestore pushes an update (e.g. after a stamp
/// is earned and the Cloud Function updates `current_tier`).
@riverpod
Stream<List<CommerceProgress>> clientProgressStream(Ref ref) {
  final auth = ref.watch(authProvider).asData?.value;
  if (auth == null || !auth.isClient) return Stream.value([]);

  // Mock shortcut
  if (auth.id == 'mock_client_test_id') return Stream.value([]);

  final firestore = getIt<FirebaseFirestore>();

  return firestore
      .collection('client_commerce_progress')
      .where('client_id', isEqualTo: auth.id)
      .snapshots()
      .map(
        (snap) => snap.docs.map((doc) {
          final data = doc.data();
          return CommerceProgressDto.fromJson({
            ...data,
            'id': doc.id,
          }).toEntity();
        }).toList(),
      )
      .handleError((error) {
        AppLogger.e(
          'GamificationNotifier',
          'Error in clientProgressStream',
          error,
        );
        return <CommerceProgress>[];
      });
}

/// Combines all active Commerces with the user's per-commerce progress,
/// **yielding a new list on every Firestore progress emission** so that tier
/// upgrades and stamp counts are immediately reflected in the UI without
/// needing a manual `ref.invalidate`.
@riverpod
Stream<List<Commerce>> gamifiedLobbyCommerces(Ref ref) async* {
  // Watching these two providers re-runs the async generator on every change.
  final commercesAsync = ref.watch(activeCommercesProvider);
  final progressAsync = ref.watch(clientProgressStreamProvider);

  final commerces = commercesAsync.asData?.value ?? [];
  final progresses = progressAsync.asData?.value ?? [];

  // O(n) lookup map: commerceId → CommerceProgress
  final progressMap = {for (final p in progresses) p.commerceId: p};

  yield commerces.map((c) {
    final myProgress = progressMap[c.id];
    return myProgress != null ? c.copyWith(userProgress: myProgress) : c;
  }).toList();
}

/// Watches a single commerce–progress document for a specific local.
@riverpod
Stream<CommerceProgress?> singleClientProgress(Ref ref, String commerceId) {
  final auth = ref.watch(authProvider).asData?.value;
  if (auth == null) return Stream.value(null);

  final firestore = getIt<FirebaseFirestore>();
  return firestore
      .collection('client_commerce_progress')
      .where('client_id', isEqualTo: auth.id)
      .where('commerce_id', isEqualTo: commerceId)
      .limit(1)
      .snapshots()
      .map((snap) {
        if (snap.docs.isEmpty) return null;
        final doc = snap.docs.first;
        return CommerceProgressDto.fromJson({
          ...doc.data(),
          'id': doc.id,
        }).toEntity();
      })
      .distinct();
}

/// Combines a specific Commerce with the user's progress for it.
/// Targeted for the Detail screen to ensure maximum reactivity.
@riverpod
Stream<Commerce?> singleGamifiedCommerce(Ref ref, String id) async* {
  final commerceAsync = ref.watch(singleCommerceProvider(id));
  final progressAsync = ref.watch(singleClientProgressProvider(id));

  final commerce = commerceAsync.value;
  final progress = progressAsync.value;

  if (commerce == null) {
    yield null;
  } else {
    yield commerce.copyWith(userProgress: progress);
  }
}

/// A simple stream that emits every second to force UI countdown updates (e.g. QR expiry).
@riverpod
Stream<DateTime> currentSecond(Ref ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now());
}

/// A simple stream that emits every minute to force UI countdown updates.
@riverpod
Stream<DateTime> currentMinute(Ref ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now());
}
