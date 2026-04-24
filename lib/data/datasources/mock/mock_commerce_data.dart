// lib/data/datasources/mock/mock_commerce_data.dart
// ─────────────────────────────────────────────────────────────────────────────
// Beautifully crafted mock data for the Home Screen presentation.
// Generates realistic businesses in different cities to test geolocation logic.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/commerce_progress.dart';
import 'package:fidelidapp/domain/entities/commerce_tier.dart';
import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/domain/entities/subscription_status.dart';
import 'package:fidelidapp/domain/entities/subscription_tier.dart';

/// A static provider of premium mock Commerces.
class MockCommerceData {
  static final List<Commerce> commerces = [
    // ── Santiago ───────────────────────────────────────────────────────────
    Commerce(
      id: 'com_scl_01',
      ownerId: 'owner_1',
      name: 'Café de Especialidad Origen',
      category: 'Cafetería',
      subscriptionStatus: SubscriptionStatus.active,
      subscriptionTier: SubscriptionTier.pro,
      subscriptionExpiry: DateTime.now().toUtc().add(const Duration(days: 365)),
      createdAt: DateTime.now().toUtc().subtract(const Duration(days: 60)),
      logoUrl:
          'https://images.unsplash.com/photo-1559925393-8be0ec4767c8?auto=format&fit=crop&q=80&w=200&h=200',
      bannerUrl:
          'https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&q=80&w=1200&h=600',
      description:
          'El mejor café de SCL tostado en casa, con un ambiente increíble para trabajar.',
      city: 'Santiago',
      address: 'Providencia 1234, Santiago',
      latitude: -33.42628,
      longitude: -70.61200,
      rating: 4.8,
      acceptsDonations: true,
      hasPointsSystem: true,
      gamificationSettings: const GamificationSettings(
        rewardPerStamp: 60,
        rewardPerPrize: 300,
      ),
      likesCount: 154,
      totalCustomers: 890,
      instagramUrl: 'https://instagram.com/cafe.origen',
      websiteUrl: 'https://cafeorigen.com',
      userProgress: const CommerceProgress(
        clientId: 'test_client_1',
        commerceId: 'com_scl_01',
        totalExp: 240,
        currentTier: CommerceTier.bronze,
        currentStamps: 4,
        redemptionsCount: 0,
        hasLiked: true,
      ),
    ),
    Commerce(
      id: 'com_scl_02',
      ownerId: 'owner_2',
      name: 'Sushi Nikkei Oishi',
      category: 'Restaurante',
      subscriptionStatus: SubscriptionStatus.active,
      subscriptionTier: SubscriptionTier.pro,
      subscriptionExpiry: DateTime.now().toUtc().add(const Duration(days: 365)),
      createdAt: DateTime.now().toUtc().subtract(const Duration(days: 120)),
      logoUrl:
          'https://images.unsplash.com/photo-1544026220-410a561121d5?auto=format&fit=crop&q=80&w=200&h=200',
      bannerUrl:
          'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?auto=format&fit=crop&q=80&w=1200&h=600',
      description:
          'Fusión japonesa-peruana de alta cocina, ideal para cenas de pareja o negocios.',
      city: 'Santiago',
      address: 'Alonso de Córdova 4321, Vitacura',
      latitude: -33.39803,
      longitude: -70.59737,
      rating: 4.9,
      acceptsDonations: false,
      hasPointsSystem: true,
      gamificationSettings: const GamificationSettings(
        rewardPerStamp: 100,
        rewardPerPrize: 600,
      ),
      likesCount: 320,
      totalCustomers: 450,
      instagramUrl: 'sushinikkei_cl', // Test handle format
      websiteUrl: 'www.sushinikkei.cl', // Test missing scheme
      userProgress: const CommerceProgress(
        clientId: 'test_client_1',
        commerceId: 'com_scl_02',
        totalExp: 1600,
        currentTier: CommerceTier.gold,
        currentStamps: 10,
        redemptionsCount: 2,
        hasLiked: false,
      ),
    ),
    Commerce(
      id: 'com_scl_03',
      ownerId: 'owner_3',
      name: 'Gimnasio IronHouse',
      category: 'Salud y Deporte',
      subscriptionStatus: SubscriptionStatus.active,
      subscriptionTier: SubscriptionTier.lite,
      subscriptionExpiry: DateTime.now().toUtc().add(const Duration(days: 180)),
      createdAt: DateTime.now().toUtc().subtract(const Duration(days: 90)),
      logoUrl:
          'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&q=80&w=200&h=200',
      bannerUrl:
          'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&q=80&w=1200&h=600',
      description:
          'Equipamiento de primer nivel para tus rutinas de musculación y crossfit.',
      city: 'Santiago',
      address: 'Av. Las Condes 5678, Las Condes',
      latitude: -33.40795,
      longitude: -70.56543,
      rating: 4.5,
      acceptsDonations: false,
      hasPointsSystem: false, // No points system
      likesCount: 89,
      totalCustomers: 300,
      // ESCENARIO 3: Comercio NUEVO para el usuario, 0 stamps, 0 EXP.
      userProgress: const CommerceProgress(
        clientId: 'test_client_1',
        commerceId: 'com_scl_03',
        totalExp: 0,
        currentTier: CommerceTier.bronze,
        currentStamps: 0,
        redemptionsCount: 0,
        hasLiked: false,
      ),
    ),

    // ── Viña del Mar ───────────────────────────────────────────────────────
    Commerce(
      id: 'com_vina_01',
      ownerId: 'owner_4',
      name: 'Heladería Artesanal Gelato',
      category: 'Heladería',
      subscriptionStatus: SubscriptionStatus.active,
      subscriptionTier: SubscriptionTier.lite,
      subscriptionExpiry: DateTime.now().toUtc().add(const Duration(days: 365)),
      createdAt: DateTime.now().toUtc().subtract(const Duration(days: 40)),
      logoUrl:
          'https://images.unsplash.com/photo-1570197781417-0a82375c9371?auto=format&fit=crop&q=80&w=200&h=200',
      bannerUrl:
          'https://images.unsplash.com/photo-1497034825429-c343d7c6a68f?auto=format&fit=crop&q=80&w=1200&h=600',
      description: 'Helados 100% artesanales con sabores únicos frente al mar.',
      city: 'Viña del Mar',
      address: 'Av. San Martín 888, Viña del Mar',
      latitude: -33.00755,
      longitude: -71.55403,
      rating: 4.7,
      acceptsDonations: true,
      hasPointsSystem: true,
      gamificationSettings: const GamificationSettings(
        rewardPerStamp: 30,
        rewardPerPrize: 150,
      ),
      likesCount: 1200,
      totalCustomers: 2500,
    ),
    Commerce(
      id: 'com_vina_02',
      ownerId: 'owner_5',
      name: 'Boutique La Playa',
      category: 'Ropa',
      subscriptionStatus: SubscriptionStatus.active,
      subscriptionTier: SubscriptionTier.lite,
      subscriptionExpiry: DateTime.now().toUtc().add(const Duration(days: 365)),
      createdAt: DateTime.now().toUtc().subtract(const Duration(days: 200)),
      logoUrl:
          'https://images.unsplash.com/photo-1441984904996-e0b6ba687e04?auto=format&fit=crop&q=80&w=200&h=200',
      bannerUrl:
          'https://images.unsplash.com/photo-1441984904996-e0b6ba687e04?auto=format&fit=crop&q=80&w=1200&h=600',
      description:
          'Tendencias de verano, ropa exclusiva y accesorios de playa con estilo.',
      city: 'Viña del Mar',
      address: 'Libertad 123, Viña del Mar',
      latitude: -33.01633,
      longitude: -71.55113,
      rating: 4.6,
      acceptsDonations: false,
      hasPointsSystem: true,
      likesCount: 45,
      totalCustomers: 120,
    ),

    // ── Concepción ─────────────────────────────────────────────────────────
    Commerce(
      id: 'com_conce_01',
      ownerId: 'owner_6',
      name: 'Bar La Plaza',
      category: 'Bar',
      subscriptionStatus: SubscriptionStatus.active,
      subscriptionTier: SubscriptionTier.pro,
      subscriptionExpiry: DateTime.now().toUtc().add(const Duration(days: 365)),
      createdAt: DateTime.now().toUtc().subtract(const Duration(days: 300)),
      logoUrl:
          'https://images.unsplash.com/photo-1514933651103-005eec06c04b?auto=format&fit=crop&q=80&w=200&h=200',
      bannerUrl:
          'https://images.unsplash.com/photo-1514933651103-005eec06c04b?auto=format&fit=crop&q=80&w=1200&h=600',
      description:
          'Cervezas artesanales y las mejores tapas de Conce en pleno centro.',
      city: 'Concepción',
      address: 'Barros Arana 455, Concepción',
      latitude: -36.82701,
      longitude: -73.05031,
      rating: 4.4,
      acceptsDonations: true,
      hasPointsSystem: true,
      gamificationSettings: const GamificationSettings(
        rewardPerStamp: 150,
        rewardPerPrize: 900,
      ),
      likesCount: 410,
      totalCustomers: 600,
    ),

    // ── Arica ──────────────────────────────────────────────────────────────
    Commerce(
      id: 'com_ari_01',
      ownerId: 'owner_7',
      name: 'Panadería El Morro',
      category: 'Panadería',
      subscriptionStatus: SubscriptionStatus.active,
      subscriptionTier: SubscriptionTier.pro,
      subscriptionExpiry: DateTime.now().toUtc().add(const Duration(days: 365)),
      createdAt: DateTime.now().toUtc().subtract(const Duration(days: 150)),
      logoUrl:
          'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&q=80&w=200&h=200',
      bannerUrl:
          'https://images.unsplash.com/photo-1549931319-a44131548e67?auto=format&fit=crop&q=80&w=1200&h=600',
      description: 'El mejor pan batido de Arica, calientito todas las mañanas.',
      city: 'Arica',
      address: 'Arturo Prat 45, Arica',
      latitude: -18.4746,
      longitude: -70.3126,
      rating: 4.8,
      acceptsDonations: false,
      hasPointsSystem: true,
      gamificationSettings: const GamificationSettings(
        rewardPerStamp: 40,
        rewardPerPrize: 200,
      ),
      likesCount: 88,
      totalCustomers: 450,
    ),
    Commerce(
      id: 'com_ari_02',
      ownerId: 'owner_8',
      name: 'Surf School Chinchorro',
      category: 'Deportes',
      subscriptionStatus: SubscriptionStatus.active,
      subscriptionTier: SubscriptionTier.pro,
      subscriptionExpiry: DateTime.now().toUtc().add(const Duration(days: 365)),
      createdAt: DateTime.now().toUtc().subtract(const Duration(days: 80)),
      logoUrl:
          'https://images.unsplash.com/photo-1502680390469-be75c86b636f?auto=format&fit=crop&q=80&w=200&h=200',
      bannerUrl:
          'https://images.unsplash.com/photo-1502680390469-be75c86b636f?auto=format&fit=crop&q=80&w=1200&h=600',
      description: 'Aprende a surfear en las cálidas aguas de la playa Chinchorro.',
      city: 'Arica',
      address: 'Playa Chinchorro S/N, Arica',
      latitude: -18.4600,
      longitude: -70.3015,
      rating: 4.9,
      acceptsDonations: true,
      hasPointsSystem: true,
      likesCount: 230,
      totalCustomers: 1200,
    ),
  ];
}
