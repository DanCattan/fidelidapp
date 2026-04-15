// lib/data/repositories/firestore_gift_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';
import 'package:fidelidapp/domain/repositories/i_gift_repository.dart';
import 'package:injectable/injectable.dart';

@Singleton(as: IGiftRepository)
class FirestoreGiftRepository implements IGiftRepository {
  FirestoreGiftRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Stream<List<ReceivedGift>> watchClientGifts(String clientId) {
    return _firestore
        .collection('clients')
        .doc(clientId)
        .collection('gifts')
        .orderBy('received_at', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return ReceivedGift.fromJson(doc.id, doc.data());
      }).toList();
    });
  }

  @override
  Future<void> deleteGift(String clientId, String giftId) async {
    await _firestore
        .collection('clients')
        .doc(clientId)
        .collection('gifts')
        .doc(giftId)
        .delete();
  }
}
