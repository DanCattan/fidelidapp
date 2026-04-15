// lib/core/services/location_service.dart
// ─────────────────────────────────────────────────────────────────────────────
// Service for handling location permissions, fetching coordinates, and
// reverse-geocoding them into a city name.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';

import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'location_service.g.dart';

/// A Data object holding the user's location details.
class UserLocation {
  const UserLocation({
    required this.latitude,
    required this.longitude,
    required this.city,
  });

  final double latitude;
  final double longitude;
  final String city;

  @override
  String toString() => 'UserLocation($city, $latitude, $longitude)';
}

/// A service to interact with device location capabilities.
class LocationService {
  /// Ensures location services are enabled and permissions are granted,
  /// then fetches the current position and reverse-geocodes it to a city.
  Future<UserLocation> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 1. Test if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Los servicios de ubicación están deshabilitados.');
    }

    // 2. Check and request permissions.
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Los permisos de ubicación fueron denegados.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Los permisos de ubicación están denegados permanentemente, no podemos solicitar permisos.',
      );
    }

    // 3. Get position with a strict timeout to avoid infinite freezes.
    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 4));
    } on Exception catch (_) {
      // 3b. Fallback to last known if current times out or fails
      position = await Geolocator.getLastKnownPosition();
    }

    if (position == null) {
      throw Exception('No pudimos determinar tu ubicación actual.');
    }

    // 4. Reverse geocode to get the city.
    String city = 'Ubicación Desconocida';
    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        // Depending on platform/region, city might be in locality or subAdministrativeArea
        city = place.locality ?? place.subAdministrativeArea ?? 'Tu Ciudad';
      }
    } on Exception catch (_) {
      // Ignored: geocoding failed, but we have coords.
    }

    return UserLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      city: city,
    );
  }

  /// Calculates the distance in meters between two coordinates.
  double getDistanceInMeters(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }
}

/// Provides a singleton instance of LocationService.
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

@riverpod
class UserLocationNotifier extends _$UserLocationNotifier {
  @override
  FutureOr<UserLocation> build() async {
    // Return the real location or a fallback
    return _fetchRealLocationInternal();
  }

  Future<UserLocation> _fetchRealLocationInternal() async {
    try {
      final service = ref.read(locationServiceProvider);
      return await service.getCurrentLocation();
    } on Exception catch (e) {
      AppLogger.w('UserLocationNotifier', 'Location fetch failed: $e. Falling back to Santiago.');
      // Provide a fallback location if permission is denied or service fails
      return const UserLocation(
        latitude: -33.4372,
        longitude: -70.6506,
        city: 'Santiago',
      );
    }
  }

  void updateCity(String cityName) {
    final current = state.value;
    if (current == null) return;

    // In a real app, we might look up coords for the city.
    // For now, we update the city name and keep coordinates if they exist.
    state = AsyncData(
      UserLocation(
        latitude: current.latitude,
        longitude: current.longitude,
        city: cityName,
      ),
    );
  }

  void updateLocation(UserLocation loc) {
    state = AsyncData(loc);
  }

  /// Restores the automatic geolocalized position.
  Future<void> restoreAutomatic() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchRealLocationInternal());
  }
}

/// A mock list of major cities for the selector.
final supportedCitiesProvider = Provider<List<String>>((ref) {
  return [
    'Arica',
    'Iquique',
    'Antofagasta',
    'Copiapó',
    'La Serena',
    'Coquimbo',
    'Viña del Mar',
    'Valparaíso',
    'Santiago',
    'Rancagua',
    'Talca',
    'Chillán',
    'Concepción',
    'Los Ángeles',
    'Temuco',
    'Valdivia',
    'Osorno',
    'Puerto Montt',
    'Coyhaique',
    'Punta Arenas',
  ];
});
