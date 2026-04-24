// lib/core/services/geofence_service.dart

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/core/services/notification_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';
import 'package:permission_handler/permission_handler.dart';

@lazySingleton
class GeofenceService {

  GeofenceService(this._firestore, this._notificationService);
  static const String _tag = 'GeofenceService';
  
  final FirebaseFirestore _firestore;
  final NotificationService _notificationService;
  
  StreamSubscription<Position>? _positionStream;
  final Set<String> _triggeredPromotions = {};
  DateTime? _lastFetchTime;
  List<Map<String, dynamic>> _nearbyCommerces = [];

  GeolocatorPlatform get _geolocator => GeolocatorPlatform.instance;

  /// Starts monitoring user location for proximity alerts.
  Future<void> startMonitoring() async {
    // 1. Check Permissions
    final status = await Permission.locationAlways.request();
    if (!status.isGranted) {
      final whenInUse = await Permission.locationWhenInUse.request();
      if (!whenInUse.isGranted) {
        AppLogger.w(_tag, 'Location permission denied. Geofencing disabled.');
        return;
      }
    }

    // 2. Setup Location Stream
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.medium,
      distanceFilter: 50, // Only update every 50 meters
    );

    _positionStream = _geolocator.getPositionStream(locationSettings: locationSettings).listen(
      _onLocationUpdate,
      onError: (e) => AppLogger.e(_tag, 'Location stream error', e),
    );

    AppLogger.i(_tag, 'Geofencing monitoring started');
  }

  void stopMonitoring() {
    _positionStream?.cancel();
    AppLogger.i(_tag, 'Geofencing monitoring stopped');
  }

  Future<void> _onLocationUpdate(Position position) async {
    // 1. Refresh nearby commerces every 15 minutes to save Firebase reads
    if (_lastFetchTime == null || 
        DateTime.now().difference(_lastFetchTime!).inMinutes > 15) {
      await _fetchNearbyCommercesWithGeofences();
    }

    // 2. Check each nearby commerce
    for (final commerce in _nearbyCommerces) {
      final double lat = commerce['latitude'];
      final double lng = commerce['longitude'];
      final int radius = commerce['geofenceRadius'] ?? 200;
      final String commerceId = commerce['id'];

      final distance = _geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        lat,
        lng,
      );

      if (distance <= radius) {
        await _checkAndTriggerPromotion(commerceId, commerce['name']);
      }
    }
  }

  Future<void> _fetchNearbyCommercesWithGeofences() async {
    try {
      // Only fetch if user is authenticated to avoid Permission Denied errors
      if (FirebaseAuth.instance.currentUser == null) {
        AppLogger.i(_tag, 'Skipping geofence fetch: User not authenticated');
        return;
      }

      // For Phase 1, we fetch ALL commerces with geofenceActive = true.
      // In a very large app, we'd use a Geoquery, but for cost-efficiency with few commerces,
      // a simple filtered query is fine if the list isn't massive.
      final snapshot = await _firestore
          .collection('commerces')
          .where('geofenceActive', isEqualTo: true)
          .get();

      _nearbyCommerces = snapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();

      _lastFetchTime = DateTime.now();
      AppLogger.i(_tag, 'Fetched ${_nearbyCommerces.length} geofence-enabled commerces');
    } catch (e) {
      AppLogger.e(_tag, 'Error fetching nearby commerces', e);
    }
  }

  Future<void> _checkAndTriggerPromotion(String commerceId, String commerceName) async {
    // Avoid re-triggering the same commerce alert too often (e.g., once per day)
    final triggerId = '${commerceId}_${DateTime.now().day}';
    if (_triggeredPromotions.contains(triggerId)) return;

    try {
      // Find the most recent active proximity promotion for this commerce
      final promoSnapshot = await _firestore
          .collection('promotions')
          .where('commerceId', isEqualTo: commerceId)
          .where('type', isEqualTo: 'proximity')
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (promoSnapshot.docs.isNotEmpty) {
        final data = promoSnapshot.docs.first.data();
        
        await _notificationService.showLocalNotification(
          title: data['title'] ?? '¡Estás cerca de $commerceName!',
          body: data['body'] ?? 'Pasa a vernos y descubre nuestras ofertas.',
        );

        _triggeredPromotions.add(triggerId);
        AppLogger.i(_tag, 'Geofence triggered for $commerceName');
      }
    } catch (e) {
      AppLogger.e(_tag, 'Error checking promotion for geofence', e);
    }
  }
}
