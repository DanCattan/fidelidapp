// lib/presentation/viewmodels/commerce/commerce_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Riverpod providers for Commerce data.
//
// commercesByOwnerProvider: watches all commerces for the logged-in owner.
// currentCommerceProvider:  the first/active commerce (most owners have one).
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/data/models/commerce_dto.dart';
import 'package:fidelidapp/data/models/gamification_settings_dto.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/domain/entities/subscription_status.dart';
import 'package:fidelidapp/domain/entities/subscription_tier.dart' as sub;
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'commerce_notifier.g.dart';

/// Watches all commerces for the currently authenticated commerce owner.
///
/// Returns an empty list for client-role users.
@riverpod
Stream<List<Commerce>> commercesByOwner(Ref ref) {
  final authState = ref.watch(authProvider);
  final user = authState.asData?.value;

  if (user == null || !user.isCommerce) {
    return Stream.value([]);
  }

  final firestore = getIt<FirebaseFirestore>();

  return firestore
      .collection('commerces')
      .where('owner_id', isEqualTo: user.id)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((doc) => CommerceDto.fromJson({...doc.data(), 'id': doc.id}))
            .map((dto) => dto.toEntity())
            .toList(),
      )
      .distinct((prev, next) {
        if (prev.length != next.length) return false;
        for (int i = 0; i < prev.length; i++) {
          if (prev[i] != next[i]) return false;
        }
        return true;
      })
      .handleError((error) {
        AppLogger.e(
          'CommerceNotifier',
          'Error or Timeout on commercesByOwner snapshot',
          error,
        );
        // We rethrow to allow the UI to handle it as an AsyncError
        throw error;
      });
}

/// Watches all active commerces from the database (used natively by Clients in HomeScreen).
@riverpod
Stream<List<Commerce>> activeCommerces(Ref ref) {
  final firestore = getIt<FirebaseFirestore>();

  // In a real production app, we would paginate and geofilter this query.
  // For now, we fetch all active commerces.
  return firestore
      .collection('commerces')
      .snapshots()
      .map(
        (snap) => snap.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return CommerceDto.fromJson(data).toEntity();
        }).toList(),
      )
      .handleError((error) {
        AppLogger.e(
          'CommerceNotifier',
          'Error on activeCommerces snapshot',
          error,
        );
        throw error;
      });
}

/// Watches a single commerce by ID.
@riverpod
Stream<Commerce?> singleCommerce(Ref ref, String id) {
  final firestore = getIt<FirebaseFirestore>();
  return firestore.collection('commerces').doc(id).snapshots().map((doc) {
    if (!doc.exists) return null;
    final data = doc.data()!;
    data['id'] = doc.id;
    return CommerceDto.fromJson(data).toEntity();
  });
}

/// A boolean provider that acts as the master guard for premium features.
/// It returns true if the current commerce has an active Pro or Trial subscription.
@riverpod
bool isPremium(Ref ref) {
  final commerce = ref.watch(currentCommerceProvider);
  return commerce?.hasPremiumAccess ?? false;
}

/// The primary (first) commerce for the logged-in owner, or null.
@riverpod
Commerce? currentCommerce(Ref ref) {
  final user = ref.watch(authProvider).asData?.value;
  final commerces = ref.watch(commercesByOwnerProvider);

  if (user?.id == 'mock_commerce_test_id') {
    return Commerce(
      id: 'mock_commerce_test_id',
      ownerId: 'mock_commerce_test_id',
      name: 'Restaurante Demo',
      category: 'Restaurante',
      subscriptionStatus: SubscriptionStatus.active,
      subscriptionTier: sub.SubscriptionTier.pro,
      subscriptionExpiry: DateTime.now().add(const Duration(days: 30)),
      createdAt: DateTime.now(),
    );
  }

  return commerces.asData?.value.firstOrNull;
}

/// State notifier for commerce-related write operations.
@riverpod
class CommerceNotifier extends _$CommerceNotifier {
  static const _tag = 'CommerceNotifier';

  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Creates a new commerce for the logged-in owner with full profile data.
  Future<String?> createCommerce({
    String? id, // Añadido parámetro opcional id
    required String name,
    required String category,
    String? description,
    String? address,
    String? city,
    String? phone,
    String? logoUrl,
    String? bannerUrl,
    String? menuUrl,
    String? openingHours,
    String? openTime,
    String? closeTime,
    String? brandColor,
    String? instagramUrl,
    String? websiteUrl,
    double? latitude,
    double? longitude,
    int cooldownMinutes = 60,
    int streakTimeoutDays = 3,
    int tierTimeoutDays = 30,
    bool acceptsDonations = false,
    sub.SubscriptionTier subscriptionTier = sub.SubscriptionTier.lite,
  }) async {
    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser == null) return 'No hay sesión activa.';

    final user = ref.read(authProvider).asData?.value;
    if (user != null && !user.isCommerce) {
      return 'Solo cuentas de comercio pueden crear locales.';
    }
    
    final ownerId = user?.id ?? fbUser.uid;

    final trimmedName = name.trim();
    final trimmedCategory = category.trim();
    if (trimmedName.isEmpty) return 'El nombre del comercio es requerido.';
    if (trimmedCategory.isEmpty) return 'La categoría es requerida.';

    state = const AsyncLoading();
    try {
      final firestore = getIt<FirebaseFirestore>();
      
      // Si se pasa un ID, usamos ese documento, si no creamos uno nuevo
      final docRef = id != null 
          ? firestore.collection('commerces').doc(id) 
          : firestore.collection('commerces').doc();
          
      final dto = CommerceDto(
        id: docRef.id,
        ownerId: ownerId,
        name: trimmedName,
        category: trimmedCategory,
        subscriptionStatus: SubscriptionStatus.active.value,
        subscriptionTier: subscriptionTier.value,
        subscriptionExpiry: DateTime.now()
            .toUtc()
            .add(const Duration(days: 3650)) // 10 years for testing
            .toIso8601String(),
        createdAt: DateTime.now().toUtc().toIso8601String(),
        description: description?.trim(),
        address: address?.trim(),
        city: city?.trim(),
        phone: phone?.trim(),
        logoUrl: logoUrl?.trim(),
        bannerUrl: bannerUrl?.trim(),
        menuUrl: menuUrl?.trim(),
        openingHours: openingHours?.trim(),
        openTime: openTime?.trim(),
        closeTime: closeTime?.trim(),
        brandColor: brandColor,
        instagramUrl: instagramUrl?.trim(),
        websiteUrl: websiteUrl?.trim(),
        latitude: latitude,
        longitude: longitude,
        acceptsDonations: acceptsDonations,
        hasPointsSystem: false,
        likesCount: 0,
        totalCustomers: 0,
        cooldownMinutes: cooldownMinutes,
        streakTimeoutDays: streakTimeoutDays,
        tierTimeoutDays: tierTimeoutDays,
        geofenceRadius: 200,
        geofenceActive: false,
      );
      await docRef.set(dto.toJson()..remove('id'));
      state = const AsyncData(null);
      AppLogger.i(_tag, 'Commerce created: ${docRef.id}');
      return null;
    } on FirebaseException catch (e) {
      final message = _mapFirebaseError(e);
      state = AsyncError(message, StackTrace.current);
      AppLogger.e(_tag, 'createCommerce failed', e);
      return message;
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
      AppLogger.e(_tag, 'createCommerce unexpected error', e);
      return 'Error inesperado. Por favor intenta de nuevo.';
    }
  }

  /// Updates an existing commerce's profile fields (non-subscription data).
  Future<String?> updateCommerceProfile({
    required String commerceId,
    String? name,
    String? category,
    String? description,
    String? address,
    String? city,
    String? phone,
    String? logoUrl,
    String? bannerUrl,
    String? menuUrl,
    String? openingHours,
    String? openTime,
    String? closeTime,
    String? brandColor,
    String? instagramUrl,
    String? websiteUrl,
    double? latitude,
    double? longitude,
    bool? acceptsDonations,
    bool? hasPointsSystem,
    int? cooldownMinutes,
    int? streakTimeoutDays,
    int? tierTimeoutDays,
    sub.SubscriptionTier? subscriptionTier,
  }) async {
    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser == null) return 'No hay sesión activa.';

    final user = ref.read(authProvider).asData?.value;
    if (user != null && !user.isCommerce) {
      return 'Solo cuentas de comercio pueden editar locales.';
    }

    state = const AsyncLoading();
    try {
      final firestore = getIt<FirebaseFirestore>();
      final updates = <String, dynamic>{};

      void addIfNotNull(String key, dynamic value) {
        if (value != null) updates[key] = value is String ? value.trim() : value;
      }

      addIfNotNull('name', name);
      addIfNotNull('category', category);
      addIfNotNull('description', description);
      addIfNotNull('address', address);
      addIfNotNull('city', city);
      addIfNotNull('phone', phone);
      addIfNotNull('logo_url', logoUrl);
      addIfNotNull('banner_url', bannerUrl);
      addIfNotNull('menu_url', menuUrl);
      addIfNotNull('opening_hours', openingHours);
      addIfNotNull('open_time', openTime);
      addIfNotNull('close_time', closeTime);
      addIfNotNull('brand_color', brandColor);
      addIfNotNull('instagram_url', instagramUrl);
      addIfNotNull('website_url', websiteUrl);
      addIfNotNull('latitude', latitude);
      addIfNotNull('longitude', longitude);
      if (hasPointsSystem != null) updates['has_points_system'] = hasPointsSystem;
      if (cooldownMinutes != null) updates['cooldown_minutes'] = cooldownMinutes;
      if (streakTimeoutDays != null) updates['streak_timeout_days'] = streakTimeoutDays;
      if (tierTimeoutDays != null) updates['tier_timeout_days'] = tierTimeoutDays;
      if (subscriptionTier != null) {
        updates['subscription_tier'] = subscriptionTier.value;
      }

      if (updates.isEmpty) {
        state = const AsyncData(null);
        AppLogger.w(_tag, 'updateCommerceProfile: No changes to apply for $commerceId');
        return null;
      }

      AppLogger.i(_tag, 'updateCommerceProfile: Updating $commerceId with: $updates');
      await firestore.collection('commerces').doc(commerceId).update(updates);
      
      if (!ref.mounted) return null;
      state = const AsyncData(null);
      AppLogger.i(_tag, 'updateCommerceProfile: SUCCESS for $commerceId');
      return null;
    } on FirebaseException catch (e) {
      final message = _mapFirebaseError(e);
      if (ref.mounted) {
        state = AsyncError(message, StackTrace.current);
      }
      AppLogger.e(_tag, 'updateCommerceProfile failed', e);
      return message;
    } catch (e) {
      if (ref.mounted) {
        state = AsyncError(e, StackTrace.current);
      }
      AppLogger.e(_tag, 'updateCommerceProfile unexpected error', e);
      return 'Error inesperado. Por favor intenta de nuevo.';
    }
  }

  /// Maps Firebase error codes to human-readable Spanish messages.
  String _mapFirebaseError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'No tienes permisos para realizar esta acción.';
      case 'unavailable':
        return 'Servicio no disponible. Verifica tu conexión.';
      case 'not-found':
        return 'Comercio no encontrado.';
      default:
        return 'Error del servidor: ${e.message ?? e.code}';
    }
  }



  Future<void> updateGamificationSettings(
    String commerceId,
    GamificationSettings settings, {
    String? brandColor,
    int? stampAmount,
    String? stampIcon,
  }) async {
    final keepAliveLink = ref.keepAlive();
    if (ref.mounted) state = const AsyncLoading();

    try {
      final firestore = getIt<FirebaseFirestore>();
      final dto = GamificationSettingsDto.fromEntity(settings);

      AppLogger.i(_tag, 'Updating settings for $commerceId: ${dto.toJson()}');

      final batch = firestore.batch();
      
      // Update commerce document
      final commerceUpdates = <String, dynamic>{
        'gamification_settings': dto.toJson(),
      };
      if (brandColor != null) commerceUpdates['brand_color'] = brandColor;
      
      batch.update(
        firestore.collection('commerces').doc(commerceId),
        commerceUpdates,
      );

      // Find and update loyalty program
      final snap = await firestore
          .collection('loyalty_programs')
          .where('commerce_id', isEqualTo: commerceId)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        final programUpdates = <String, dynamic>{
          'gamification_settings': dto.toJson(),
        };
        if (brandColor != null) programUpdates['brand_color'] = brandColor;
        if (stampAmount != null) programUpdates['stamp_amount'] = stampAmount;
        if (stampIcon != null) programUpdates['stamp_icon'] = stampIcon;

        batch.update(snap.docs.first.reference, programUpdates);
      }

      await batch.commit();

      if (ref.mounted) state = const AsyncData(null);
      AppLogger.i(_tag, 'Gamification settings unified for $commerceId');
    } catch (e) {
      if (ref.mounted) state = AsyncError(e, StackTrace.current);
      AppLogger.e(_tag, 'updateGamificationSettings failed', e);
      rethrow;
    } finally {
      keepAliveLink.close();
    }
  }
}
