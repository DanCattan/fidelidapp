// lib/presentation/viewmodels/gamification/gamification_settings_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Provides GamificationSettings for the CURRENT COMMERCE and persists changes.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/data/models/gamification_settings_dto.dart';
import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Streams the current commerce's GamificationSettings from Firestore.
final gamificationSettingsProvider =
    StreamProvider.autoDispose<GamificationSettings>((ref) {
      final commerce = ref.watch(currentCommerceProvider);
      if (commerce == null) {
        return Stream.value(const GamificationSettings());
      }

      final firestore = getIt<FirebaseFirestore>();
      return firestore
          .collection('loyalty_programs')
          .where('commerce_id', isEqualTo: commerce.id)
          .limit(1)
          .snapshots()
          .map((snap) {
            if (snap.docs.isEmpty) return const GamificationSettings();
            final doc = snap.docs.first;
            final raw = doc.data();
            final settingsMap =
                raw['gamification_settings'] as Map<String, dynamic>?;
            if (settingsMap == null) {
              return const GamificationSettings(
                programDocumentId: null,
              ).copyWith(programDocumentId: doc.id);
            }
            return GamificationSettingsDto.fromJson(
              settingsMap,
            ).toEntity(docId: doc.id);
          });
    });

/// Persists a mutated [GamificationSettings] to the commerce program document.
/// Accepts both [WidgetRef] and [Ref] via the common [ProviderContainer] interface.
Future<void> saveGamificationSettings(
  WidgetRef ref,
  GamificationSettings settings,
) async {
  final commerce = ref.read(currentCommerceProvider);
  if (commerce == null) return;

  final firestore = getIt<FirebaseFirestore>();
  final dto = GamificationSettingsDto.fromEntity(settings);

  if (settings.programDocumentId != null) {
    final batch = firestore.batch();
    
    // Update loyalty programs
    batch.update(
      firestore.collection('loyalty_programs').doc(settings.programDocumentId),
      {'gamification_settings': dto.toJson()},
    );

    // Also update commerce document so clients see the change immediately
    batch.set(
      firestore.collection('commerces').doc(commerce.id),
      {'gamification_settings': dto.toJson()},
      SetOptions(merge: true),
    );

    await batch.commit();
    return;
  }

  // Fallback to query
  final snap = await firestore
      .collection('loyalty_programs')
      .where('commerce_id', isEqualTo: commerce.id)
      .limit(1)
      .get();

  if (snap.docs.isEmpty) return;

  final batch = firestore.batch();
  
  batch.update(snap.docs.first.reference, {
    'gamification_settings': dto.toJson(),
  });

  batch.set(
    firestore.collection('commerces').doc(commerce.id),
    {'gamification_settings': dto.toJson()},
    SetOptions(merge: true),
  );

  await batch.commit();
}
