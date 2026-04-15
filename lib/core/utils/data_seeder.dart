// lib/core/utils/data_seeder.dart
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';

/// Utility to generate mock transactions and programs purely for UI demonstrations.
/// Data created here is tagged with "is_mock": true for easy deletion later without
/// affecting the real system data.
class DataSeeder {
  static const String _tag = 'DataSeeder';

  /// Seeds mock transactions and programs for the given commerce.
  static Future<void> seedMockData(String commerceId) async {
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();

    try {
      // 1. Create a Mock Program
      final programId = 'mock_program_${DateTime.now().millisecondsSinceEpoch}';
      batch.set(firestore.collection('loyalty_programs').doc(programId), {
        'commerce_id': commerceId,
        'name': 'Programa VIP (Mock)',
        'description': 'Generado para probar métricas',
        'points_per_unit': 1,
        'is_active': true,
        'stamp_amount': 10,
        'created_at': FieldValue.serverTimestamp(),
        'is_mock': true,
      });

      // 2. Create Mock Transactions and track points
      final now = DateTime.now();
      final mockClients = [
        'ALEXA99',
        'BRUNO21',
        'CARLA55',
        'DIEGO88',
        'ELENA12',
        'FABIO34',
        'GABRI77',
        'HILDA44',
        'IGORX91',
        'JULIA22',
        'KEVIN66',
        'LUCIA33',
      ];

      final random = math.Random(5678);
      final clientStats = <String, Map<String, int>>{};
      for (final id in mockClients) {
        clientStats[id] = {'exp': 0, 'stamps': 0, 'redemptions': 0};
      }

      for (int i = 0; i < 80; i++) {
        final txId = 'mock_tx_${DateTime.now().millisecondsSinceEpoch}_$i';

        final rawRandom = random.nextDouble();
        final daysAgo = (rawRandom * rawRandom * 14).toInt();

        final txDate = now.subtract(
          Duration(days: daysAgo, hours: random.nextInt(24)),
        );

        final isRedeem = random.nextInt(5) == 0;
        final clientId = mockClients[random.nextInt(mockClients.length)];
        final points = isRedeem ? -20 : 5;

        // Update local stats for progress seeding
        final stats = clientStats[clientId]!;
        stats['exp'] = (stats['exp']! + points).clamp(0, 5000);
        if (isRedeem) {
          stats['redemptions'] = stats['redemptions']! + 1;
        } else {
          stats['stamps'] = (stats['stamps']! + 1) % 10;
        }

        batch.set(firestore.collection('transactions').doc(txId), {
          'client_id': clientId,
          'commerce_id': commerceId,
          'program_id': programId,
          'type': isRedeem ? 'redeem' : 'earn',
          'points': points,
          'description': isRedeem
              ? 'Canje de Recompensa (-20 pts)'
              : 'Visita de Compra (+5 pts)',
          'created_at': Timestamp.fromDate(txDate.toUtc()),
          'is_mock': true,
        });
      }

      // 3. Create Progress Documents for Mock Clients
      for (final clientId in mockClients) {
        final stats = clientStats[clientId]!;
        final exp = stats['exp']!;
        
        String tier = 'bronze';
        if (exp >= 300) {
          tier = 'diamond';
        } else if (exp >= 150) tier = 'gold';
        else if (exp >= 50) tier = 'silver';

        batch.set(firestore.collection('client_commerce_progress').doc('${clientId}_$commerceId'), {
          'client_id': clientId,
          'commerce_id': commerceId,
          'total_exp': exp,
          'current_tier': tier,
          'current_stamps': stats['stamps'],
          'redemptions_count': stats['redemptions'],
          'has_liked': random.nextBool(),
          'current_streak': random.nextInt(4),
          'is_mock': true,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
      AppLogger.i(
        _tag,
        'Mock data seeded successfully for commerce $commerceId',
      );
    } on FirebaseException catch (e) {
      AppLogger.e(_tag, 'Failed to seed mock data: $e', e);
      rethrow;
    }
  }

  /// Deletes all mock data associated with the given commerce.
  static Future<void> deleteMockData(String commerceId) async {
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();

    try {
      // Find Mock Programs
      final programs = await firestore
          .collection('loyalty_programs')
          .where('commerce_id', isEqualTo: commerceId)
          .where('is_mock', isEqualTo: true)
          .get();

      for (final doc in programs.docs) {
        batch.delete(doc.reference);
      }

      // Find Mock Transactions
      final txs = await firestore
          .collection('transactions')
          .where('commerce_id', isEqualTo: commerceId)
          .where('is_mock', isEqualTo: true)
          .get();

      for (final doc in txs.docs) {
        batch.delete(doc.reference);
      }

      // Find Mock Progress
      final progress = await firestore
          .collection('client_commerce_progress')
          .where('commerce_id', isEqualTo: commerceId)
          .where('is_mock', isEqualTo: true)
          .get();

      for (final doc in progress.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      AppLogger.i(
        _tag,
        'Mock data deleted successfully for commerce $commerceId',
      );
    } on FirebaseException catch (e) {
      AppLogger.e(_tag, 'Failed to delete mock data: $e', e);
      rethrow;
    }
  }

  /// Creates global mock commerces so a client can see them in the Home Screen.
  static Future<void> seedClientCommerces(String? clientId) async {
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();

    try {
      final now = DateTime.now();

      final mockCommerces = [
        {
          'id': 'mock_commerce_mana_1',
          'name': 'Mana Pastelería',
          'category': 'Pastelería',
          'city': 'Arica',
          'address': 'San Marcos 448',
          'stamp_icon': 'cake',
          'brand_color': 'FF4081',
          'sim_exp': 1800,
          'sim_stamps': 8,
          'latitude': -18.4812,
          'longitude': -70.3204,
          'geofence_active': true,
          'logo_url': 'https://firebasestorage.googleapis.com/v0/b/fidelidapp-dev.appspot.com/o/mock%2Fcoffee1.png?alt=media',
        },
        {
          'id': 'mock_commerce_coffee_2',
          'name': 'Café del Puerto',
          'category': 'Cafetería',
          'city': 'Arica',
          'address': 'Prat 123',
          'stamp_icon': 'local_cafe',
          'brand_color': 'D84315',
          'sim_exp': 500,
          'sim_stamps': 3,
          'latitude': -18.4800,
          'longitude': -70.3220,
          'geofence_active': true,
          'logo_url': 'https://firebasestorage.googleapis.com/v0/b/fidelidapp-dev.appspot.com/o/mock%2Fcake1.png?alt=media',
        },
        {
          'id': 'mock_commerce_coffee_3',
          'name': 'Star Coffee Arica',
          'category': 'Cafetería',
          'city': 'Arica',
          'address': '21 de Mayo 400',
          'stamp_icon': 'coffee_maker',
          'brand_color': '004D40',
          'latitude': -18.4820,
          'longitude': -70.3180,
          'geofence_active': true,
          'sim_exp': 0,
          'sim_stamps': 0,
        },
        {
          'id': 'mock_commerce_coffee_4',
          'name': 'Muffin House',
          'category': 'Cafetería',
          'city': 'Santiago',
          'address': 'Ñuñoa 99',
          'stamp_icon': 'bakery_dining',
          'brand_color': 'FF9800',
          'sim_exp': 2500,
          'sim_stamps': 5,
        },
        {
          'id': 'mock_commerce_coffee_5',
          'name': 'Star Coffee',
          'category': 'Cafetería',
          'city': 'Santiago',
          'address': 'Las Condes 101',
          'stamp_icon': 'star',
          'brand_color': '004D40',
          'sim_exp': 0,
          'sim_stamps': 0,
        },
        {
          'id': 'mock_commerce_coffee_6',
          'name': 'Patisserie Paris',
          'category': 'Cafetería',
          'city': 'Santiago',
          'address': 'Parque Arauco',
          'stamp_icon': 'restaurant',
          'brand_color': 'F06292',
          'sim_exp': 1200,
          'sim_stamps': 2,
        },
        {
          'id': 'mock_commerce_coffee_7',
          'name': 'Donut World',
          'category': 'Cafetería',
          'city': 'Santiago',
          'address': 'Tobalaba 55',
          'stamp_icon': 'trip_origin',
          'brand_color': 'AB47BC',
          'sim_exp': 0,
          'sim_stamps': 0,
        },
        {
          'id': 'mock_commerce_coffee_8',
          'name': 'Gourmet Bakary',
          'category': 'Cafetería',
          'city': 'Santiago',
          'address': 'Irarrazaval 200',
          'stamp_icon': 'breakfast_dining',
          'brand_color': '795548',
          'sim_exp': 4000,
          'sim_stamps': 10,
        },
        {
          'id': 'mock_commerce_coffee_9',
          'name': 'Artisan Brew',
          'category': 'Cafetería',
          'city': 'Santiago',
          'address': 'Lastarria 33',
          'stamp_icon': 'outdoor_grill',
          'brand_color': '212121',
          'sim_exp': 150,
          'sim_stamps': 1,
        },
        {
          'id': 'mock_commerce_coffee_10',
          'name': 'Sweet Moments',
          'category': 'Cafetería',
          'city': 'Santiago',
          'address': 'Bellavista 77',
          'stamp_icon': 'favorite',
          'brand_color': 'EC407A',
          'sim_exp': 0,
          'sim_stamps': 0,
        },
        {
          'id': 'mock_commerce_clothing_1',
          'name': 'Urban Style',
          'category': 'Ropa',
          'city': 'Santiago',
          'address': 'Costanera Center',
          'stamp_icon': 'checkroom',
          'brand_color': '2196F3',
          'sim_exp': 0,
          'sim_stamps': 0,
        },
      ];

      for (final c in mockCommerces) {
        batch.set(firestore.collection('commerces').doc(c['id'] as String), {
          'owner_id': 'mock_owner_id',
          'name': c['name'],
          'category': c['category'],
          'city': c['city'],
          'address': c['address'],
          'subscription_status': 'active',
          'subscription_expiry': now
              .add(const Duration(days: 365))
              .toIso8601String(),
          'created_at': now.toIso8601String(),
          'has_points_system': true, // Enable points badge
          'latitude': c['latitude'] ?? -33.4489,
          'longitude': c['longitude'] ?? -70.6693,
          'geofence_active': c['geofence_active'] ?? false,
          'geofence_radius': 200,
          'is_mock': true,
        });

        // Add a loyalty program for each mock commerce
        final programId = '${c['id'] as String}_prog';
        batch.set(firestore.collection('loyalty_programs').doc(programId), {
          'commerce_id': c['id'] as String,
          'name': 'Programa ${c['name']}',
          'description': 'Acumula puntos en cada visita.',
          'points_per_unit': 5,
          'stamp_amount': 10,
          'stamp_icon': c['stamp_icon'] as String?,
          'brand_color': c['brand_color'] as String?,
          'is_active': true,
          'created_at': FieldValue.serverTimestamp(),
          'is_mock': true,
          'rewards': [
            {
              'id': '${programId}_reward_1',
              'name': 'Premio Canjeado',
              'description': 'Recompensa por fidelidad.',
              'points_cost': 10,
              'stock': -1,
              'is_active': true,
            }
          ],
        });

        // Inject User Progression Simulation
        if (clientId != null) {
          final progressId = '${clientId}_${c['id'] as String}';
          batch.set(
            firestore.collection('client_commerce_progress').doc(progressId),
            {
              'client_id': clientId,
              'commerce_id': c['id'] as String,
              'total_exp': c['sim_exp'],
              'current_stamps': c['sim_stamps'],
              'redemptions_count': (c['sim_exp'] as int) > 1000 ? 5 : 1,
              'current_tier': (c['sim_exp'] as int) >= 3000
                  ? 'diamond'
                  : (c['sim_exp'] as int) >= 1500
                  ? 'gold'
                  : (c['sim_exp'] as int) >= 500
                  ? 'silver'
                  : 'bronze',
              'has_liked': true,
              'created_at': FieldValue.serverTimestamp(),
              'updated_at': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
        }
      }

      await batch.commit();
      AppLogger.i(_tag, 'Mock commerces seeded successfully for client view');
    } on FirebaseException catch (e) {
      AppLogger.e(_tag, 'Failed to seed client mock data: $e', e);
      rethrow;
    }
  }

  /// Deletes global mock commerces created by seedClientCommerces.
  static Future<void> deleteClientCommerces() async {
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();

    try {
      final commerces = await firestore
          .collection('commerces')
          .where('is_mock', isEqualTo: true)
          .get();

      for (final doc in commerces.docs) {
        batch.delete(doc.reference);
      }

      final programs = await firestore
          .collection('loyalty_programs')
          .where('is_mock', isEqualTo: true)
          // Also implicitly deletes the ones created by Commerce mock since they have is_mock: true.
          // But here we are just cleaning up loosely.
          .get();

      for (final doc in programs.docs) {
        batch.delete(doc.reference);
      }

      // 3. Delete leftover progress
      final mockCommercesIds = commerces.docs.map((e) => e.id).toList();
      if (mockCommercesIds.isNotEmpty) {
        final progress = await firestore
            .collection('client_commerce_progress')
            .where('commerce_id', whereIn: mockCommercesIds)
            .get();

        for (final doc in progress.docs) {
          batch.delete(doc.reference);
        }
      }

      await batch.commit();
      AppLogger.i(_tag, 'Mock commerces deleted successfully');
    } on FirebaseException catch (e) {
      AppLogger.e(_tag, 'Failed to delete client mock data: $e', e);
      rethrow;
    }
  }

  /// Seeds realistic transaction history directly tied to a specific [clientId].
  /// Useful for populating the development user's "Historial" screen upon boot.
  static Future<void> seedClientHistory(String clientId) async {
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();
    final now = DateTime.now();
    final random = math.Random(1234); // Deterministic for consistent UI

    try {
      // Create some history entries directly for this clientId
      for (int i = 0; i < 15; i++) {
        final txId = 'seed_tx_${now.millisecondsSinceEpoch}_$i';

        final daysAgo = random.nextInt(30);
        final txDate = now.subtract(
          Duration(days: daysAgo, hours: random.nextInt(24)),
        );

        // 30% chance of redemption
        final isRedeem = random.nextInt(10) < 3;

        // Pick one of the mock commerces created in seedClientCommerces
        final mockCommerces = [
          'mock_commerce_coffee',
          'mock_commerce_gym',
          'mock_commerce_food',
        ];
        final commerceId = mockCommerces[random.nextInt(mockCommerces.length)];
        final programId = '${commerceId}_prog';

        batch.set(firestore.collection('transactions').doc(txId), {
          'client_id': clientId,
          'commerce_id': commerceId,
          'program_id': programId,
          'type': isRedeem ? 'redeem' : 'earn',
          'points': isRedeem ? -10 : random.nextInt(3) + 1, // -10 or 1-3 earn
          'description': isRedeem ? 'Recompensa Canjeada' : 'Puntos Acumulados',
          'created_at': Timestamp.fromDate(txDate.toUtc()),
          'is_mock': true,
        });
      }

      await batch.commit();
      AppLogger.i(
        _tag,
        'History seeded successfully for dev client: $clientId',
      );
    } on FirebaseException catch (e) {
      AppLogger.e(_tag, 'Failed to seed dev client history: $e', e);
      rethrow;
    }
  }

  /// Creates a mock commerce specifically owned by [ownerId] and a default
  /// loyalty program, so the test user can act as a Commerce without going
  /// through the UI creation flow.
  static Future<void> seedMyCommerce(String ownerId) async {
    final firestore = FirebaseFirestore.instance;

    final commerceRef = firestore.collection('commerces').doc(ownerId);
    final commerceDoc = await commerceRef.get();
    final bool exists = commerceDoc.exists;

    final batch = firestore.batch();
    final now = DateTime.now();

    try {
      // 1. Create or Update Commerce owned by this user
      // We ensure all required fields for CommerceDto are present to avoid parsing errors.
      batch.set(commerceRef, {
        'id': ownerId,
        'owner_id': ownerId,
        'name': exists
            ? (commerceDoc.data()?['name'] ?? 'Mana Pastelería (Local)')
            : 'Mana Pastelería (Local)',
        'category': 'Pastelería',
        'city': 'Arica',
        'address': 'San Marcos 448',
        'latitude': -18.4812,
        'longitude': -70.3204,
        'subscription_status': 'active',
        'subscription_tier': 'pro', // Give them pro by default in mock
        'subscription_expiry': now.add(const Duration(days: 365)).toIso8601String(),
        'created_at': exists
            ? (commerceDoc.data()?['created_at'] ?? now.toIso8601String())
            : now.toIso8601String(),
        'has_points_system': true,
        'is_mock': true,
        'cooldown_minutes': 0,
        'total_redemptions': 0,
        'total_customers': 0,
        'likes_count': 0,
      }, SetOptions(merge: true));

      // 1b. ALSO Update User Role so the app recognizes the change immediately.
      // We add display_name and created_at as safety in case the doc was missing.
      batch.set(firestore.collection('users').doc(ownerId), {
        'role': 'commerce',
        'display_name': exists
            ? (commerceDoc.data()?['name'] ?? 'Usuario')
            : 'Usuario',
        'created_at': exists
            ? (commerceDoc.data()?['created_at'] ?? now.toIso8601String())
            : now.toIso8601String(),
      }, SetOptions(merge: true));

      final String commerceId = ownerId;

      // 2. Create Loyalty Program
      final programId = '${commerceId}_prog';
      batch.set(firestore.collection('loyalty_programs').doc(programId), {
        'id': programId,
        'commerce_id': commerceId,
        'name': 'Programa VIP',
        'description': 'Acumula sellos al simular escaneos.',
        'points_per_unit': 1,
        'stamp_amount': 10,
        'stamp_icon': 'star',
        'is_active': true,
        'created_at': FieldValue.serverTimestamp(),
        'is_mock': true,
        'rewards': [
          {
            'id': '${programId}_reward_1',
            'name': 'Bebida de Cortesía',
            'description': 'Canjea 10 sellos.',
            'points_cost': 10,
            'stock': -1,
            'is_active': true,
          }
        ],
      }, SetOptions(merge: true));

      await batch.commit();
      AppLogger.i(_tag, 'Seeded my commerce successfully for owner: $ownerId');
    } on FirebaseException catch (e) {
      AppLogger.e(_tag, 'Failed to seed my commerce: $e', e);
      rethrow;
    }
  }
}
