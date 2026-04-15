// lib/data/datasources/remote/firestore_client_datasource.dart
// ─────────────────────────────────────────────────────────────────────────────
// Raw Firestore operations for the `clients/` collection.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/data/models/client_dto.dart';
import 'package:injectable/injectable.dart';

/// Wraps Firestore CRUD for the `clients/` collection.
@injectable
final class FirestoreClientDatasource {
  /// Creates [FirestoreClientDatasource].
  const FirestoreClientDatasource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _col = 'clients';

  /// Returns the client profile for [userId]. Null if not yet created.
  Future<ClientDto?> getClientByUserId(String userId) async {
    final snapshot = await _firestore
        .collection(_col)
        .where('user_id', isEqualTo: userId)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return ClientDto.fromJson({...doc.data(), 'id': doc.id});
  }

  /// Returns a client by their Firestore document [id].
  Future<ClientDto?> getClientById(String id) async {
    final doc = await _firestore.collection(_col).doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    return ClientDto.fromJson({...doc.data()!, 'id': doc.id});
  }

  /// Creates or replaces a client document.
  Future<void> setClient(ClientDto dto) async {
    final data = dto.toJson()..remove('id');
    await _firestore.collection(_col).doc(dto.id).set(data);
  }

  /// Atomically increments the client's total points.
  Future<void> incrementPoints(String clientId, int delta) async {
    await _firestore.collection(_col).doc(clientId).update({
      'total_points': FieldValue.increment(delta),
    });
  }

  /// Updates a client's tier string in Firestore.
  Future<void> updateTier(String clientId, String tier) async {
    await _firestore.collection(_col).doc(clientId).update({'tier': tier});
  }
}
