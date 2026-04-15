// lib/data/repositories/notification_repository_impl.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/data/models/client_notification_dto.dart';
import 'package:fidelidapp/domain/entities/client_notification.dart';
import 'package:fidelidapp/domain/repositories/i_notification_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: INotificationRepository)
class NotificationRepositoryImpl implements INotificationRepository {
  NotificationRepositoryImpl(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference _getCollection(String userId, bool isCommerce) {
    final collection = isCommerce ? 'commerces' : 'clients';
    return _firestore
        .collection(collection)
        .doc(userId)
        .collection('notifications');
  }

  @override
  Stream<List<ClientNotification>> getNotifications(String userId, {bool isCommerce = false}) {
    return _getCollection(userId, isCommerce)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final json = {
          ...data,
          'id': doc.id,
        };
        return ClientNotificationDto.fromJson(json).toEntity();
      }).toList();
      
      // Manual sort for robustness against missing composite indexes
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  @override
  Future<void> addNotification(String userId, ClientNotification notification, {bool isCommerce = false}) async {
    final dto = ClientNotificationDto.fromEntity(notification);
    await _getCollection(userId, isCommerce).doc(notification.id).set(dto.toJson());
  }

  @override
  Future<void> markAsRead(String userId, String notificationId, {bool isCommerce = false}) async {
    await _getCollection(userId, isCommerce).doc(notificationId).update({'is_read': true});
  }

  @override
  Future<void> markAllAsRead(String userId, {bool isCommerce = false}) async {
    final batch = _firestore.batch();
    final snapshots = await _getCollection(userId, isCommerce).where('is_read', isEqualTo: false).get();
    
    for (final doc in snapshots.docs) {
      batch.update(doc.reference, {'is_read': true});
    }
    
    await batch.commit();
  }

  @override
  Future<void> deleteNotification(String userId, String notificationId, {bool isCommerce = false}) async {
    await _getCollection(userId, isCommerce).doc(notificationId).delete();
  }
}
