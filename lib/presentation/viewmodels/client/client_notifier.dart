// lib/presentation/viewmodels/client/client_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Riverpod providers for Client profile data.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/data/models/client_dto.dart';
import 'package:fidelidapp/domain/entities/client.dart';
import 'package:fidelidapp/domain/entities/client_tier.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'client_notifier.g.dart';

/// Watches the [Client] profile for the logged-in client user.
///
/// Returns null stream for commerce-role users.
@riverpod
Stream<Client?> currentClient(Ref ref) {
  final authState = ref.watch(authProvider);
  final user = authState.asData?.value;

  if (user == null || !user.isClient) {
    return Stream.value(null);
  }

  if (user.id == 'mock_client_test_id') {
    return Stream.value(
      Client(
        id: 'mock_client_test_id',
        userId: 'mock_client_test_id',
        displayName: 'Cliente Demo',
        email: 'cliente@demo.com',
        totalPoints: 120, // Enough points to test features
        tier: ClientTier.gold,
        joinedAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
    );
  }

  final firestore = getIt<FirebaseFirestore>();

  return firestore
      .collection('clients')
      .where('user_id', isEqualTo: user.id)
      .limit(1)
      .snapshots()
      .map((snap) {
        if (snap.docs.isEmpty) return null;
        final doc = snap.docs.first;
        return ClientDto.fromJson({...doc.data(), 'id': doc.id}).toEntity();
      });
}
