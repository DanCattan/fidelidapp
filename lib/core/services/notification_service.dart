import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // If you're going to use other Firebase services in the background, such as Firestore,
  // make sure you call `Firebase.initializeApp()` first.
  AppLogger.i('NotificationService', 'Handling a background message: ${message.messageId}');
}

@lazySingleton
class NotificationService {

  NotificationService(this._firestore);
  static const String _tag = 'NotificationService';

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  /// Initializes the service, requests permissions and sets up listeners.
  Future<void> initialize() async {
    // 1. Request Permissions
    final NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    AppLogger.i(_tag, 'User granted permission: ${settings.authorizationStatus}');

    // 2. Setup Local Notifications (for foreground & geofencing)
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings();

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // 3. Create Android Channel
    if (Platform.isAndroid) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'high_importance_channel',
        'Notificaciones de Fidelidad',
        description: 'Canal para promociones y alertas cercanas.',
        importance: Importance.max,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }

    // 4. Listen for Foreground Messages
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);

    // 5. Setup Background Handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    
    // 6. Setup Token Refresh
    _fcm.onTokenRefresh.listen((token) async {
       AppLogger.i(_tag, 'FCM Token refreshed');
       final user = FirebaseAuth.instance.currentUser;
       if (user != null) {
         await syncTokenToFirestore(user.uid);
       }
    });

    // 7. Auto-sync token on auth changes
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        // Quick check if it's a commerce to sync both collections if needed
        final commerceDoc = await _firestore.collection('commerces').doc(user.uid).get();
        await syncTokenToFirestore(user.uid, isCommerce: commerceDoc.exists);
      }
    });

    AppLogger.i(_tag, 'Notification Service Initialized');
  }

  /// Saves the FCM token to the user document in Firestore.
  /// 
  /// WHY: This allows Cloud Functions to send targeted push notifications
  /// to specific users or segments.
  Future<void> syncTokenToFirestore(String userId, {bool isCommerce = false}) async {
    final token = await getToken();
    if (token == null) return;

    try {
      final batch = _firestore.batch();
      
      // Update User document
      batch.set(_firestore.collection('users').doc(userId), {
        'fcm_token': token,
        'last_token_sync': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // If it's a commerce, also update the commerce document for topic-less broadcasting
      if (isCommerce) {
        batch.set(_firestore.collection('commerces').doc(userId), {
          'fcm_token': token,
        }, SetOptions(merge: true));
      }

      await batch.commit();
      AppLogger.i(_tag, 'FCM Token synced for user: $userId (isCommerce: $isCommerce)');
    } on Exception catch (e) {
      AppLogger.e(_tag, 'Error syncing FCM token', e);
    }
  }

  /// Get the current FCM token.
  Future<String?> getToken() async {
    try {
      return await _fcm.getToken();
    } on Exception catch (e) {
      AppLogger.e(_tag, 'Error getting FCM token', e);
      return null;
    }
  }

  /// Handles messages received while the app is in foreground.
  void _onForegroundMessage(RemoteMessage message) {
    AppLogger.i(_tag, 'Foreground message received: ${message.notification?.title}');
    
    final notification = message.notification;
    final android = message.notification?.android;

    if (notification != null && android != null) {
      _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel',
            'Notificaciones de Fidelidad',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode(message.data),
      );
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    AppLogger.i(_tag, 'Notification tapped with payload: ${response.payload}');
    
    final payload = response.payload;
    if (payload != null) {
      try {
        final data = jsonDecode(payload) as Map<String, dynamic>;
        final type = data['type'] as String?;
        final commerceId = data['commerceId'] as String?;

        if (type == 'abandonment_reactivation') {
          AppLogger.i(_tag, 'Reactivación detectada para el comercio: $commerceId');
          // For now, since commerce detailing requires a full object, we route to the gifts screen or main
          // In a fully integrated router, you would navigate to: router.push('/commerce-detail', extra: fetchedCommerce)
        }
      } on Exception catch (e) {
        AppLogger.e(_tag, 'Error al decodificar payload de notificación', e);
      }
    }
  }

  /// Display a local notification (used by geofencing).
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    await _localNotifications.show(
      DateTime.now().millisecond,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'high_importance_channel',
          'Notificaciones de Fidelidad',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }
}
