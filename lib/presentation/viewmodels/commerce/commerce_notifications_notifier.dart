// lib/presentation/viewmodels/commerce/commerce_notifications_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Riverpod provider for Commerce-side notifications.
// Each scan/redeem event creates a notification doc under:
//   commerces/{commerceId}/notifications/{notifId}
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'commerce_notifications_notifier.g.dart';

/// Helper to parse multiple date formats from Firestore.
DateTime _parseDate(dynamic dateVal) {
  if (dateVal == null) return DateTime.now();
  if (dateVal is Timestamp) return dateVal.toDate();
  if (dateVal is String) return DateTime.tryParse(dateVal) ?? DateTime.now();
  if (dateVal is int) return DateTime.fromMillisecondsSinceEpoch(dateVal);
  return DateTime.now();
}

/// Represents a single notification for the commerce owner.
class CommerceNotification {
  const CommerceNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.clientId,
    this.clientName,
  });

  factory CommerceNotification.fromJson(String docId, Map<String, dynamic> json) {
    return CommerceNotification(
      id: docId,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      type: json['type'] as String? ?? 'earn',
      createdAt: _parseDate(json['created_at']),
      isRead: json['is_read'] as bool? ?? false,
      clientId: json['client_id'] as String?,
      clientName: json['client_name'] as String?,
    );
  }

  final String id;
  final String title;
  final String body;
  final String type; // 'earn' | 'redeem'
  final DateTime createdAt;
  final bool isRead;
  final String? clientId;
  final String? clientName;
}

@riverpod
Stream<List<CommerceNotification>> commerceNotifications(Ref ref) {
  final commerce = ref.watch(currentCommerceProvider);
  if (commerce == null) return Stream.value([]);

  final firestore = getIt<FirebaseFirestore>();
  return firestore
      .collection('commerces')
      .doc(commerce.id)
      .collection('notifications')
      .orderBy('created_at', descending: true)
      .limit(50)
      .snapshots()
      .map((snap) => snap.docs
          .map((d) => CommerceNotification.fromJson(d.id, d.data()))
          .toList());
}

@riverpod
int unreadCommerceNotificationsCount(Ref ref) {
  final notifs = ref.watch(commerceNotificationsProvider).value ?? [];
  return notifs.where((n) => !n.isRead).length;
}

@riverpod
class CommerceNotificationsWriter extends _$CommerceNotificationsWriter {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> markAsRead(String commerceId, String notifId) async {
    final firestore = getIt<FirebaseFirestore>();
    await firestore
        .collection('commerces')
        .doc(commerceId)
        .collection('notifications')
        .doc(notifId)
        .update({'is_read': true});
  }

  Future<void> markAllAsRead(String commerceId) async {
    final firestore = getIt<FirebaseFirestore>();
    final batch = firestore.batch();
    final snap = await firestore
        .collection('commerces')
        .doc(commerceId)
        .collection('notifications')
        .where('is_read', isEqualTo: false)
        .get();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'is_read': true});
    }
    await batch.commit();
  }
}
