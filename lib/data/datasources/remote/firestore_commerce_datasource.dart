// lib/data/datasources/remote/firestore_commerce_datasource.dart
// ─────────────────────────────────────────────────────────────────────────────
// Raw Firestore operations for the `commerces/` collection.
// Only place in the project that touches Commerce documents directly.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/data/models/commerce_dto.dart';
import 'package:injectable/injectable.dart';

/// Wraps Firestore CRUD for the `commerces/` collection.
@injectable
final class FirestoreCommerceDatasource {
  /// Creates [FirestoreCommerceDatasource].
  const FirestoreCommerceDatasource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _col = 'commerces';

  /// Returns all commerces owned by [ownerId].
  Future<List<CommerceDto>> getCommercesByOwner(String ownerId) async {
    final snapshot = await _firestore
        .collection(_col)
        .where('owner_id', isEqualTo: ownerId)
        .get();

    return snapshot.docs
        .map((doc) => CommerceDto.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  /// Returns a single commerce by [id], or null if not found.
  Future<CommerceDto?> getCommerceById(String id) async {
    final doc = await _firestore.collection(_col).doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    return CommerceDto.fromJson({...doc.data()!, 'id': doc.id});
  }

  /// Creates or fully replaces a commerce document.
  Future<void> setCommerce(CommerceDto dto) async {
    final data = dto.toJson()..remove('id');
    await _firestore.collection(_col).doc(dto.id).set(data);
  }

  /// Partially updates a commerce document.
  Future<void> updateCommerce(String id, Map<String, dynamic> fields) async {
    await _firestore.collection(_col).doc(id).update(fields);
  }
}
