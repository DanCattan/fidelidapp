// lib/presentation/viewmodels/loyalty/loyalty_program_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Riverpod providers for Loyalty Programs.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/entities/reward.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'loyalty_program_notifier.g.dart';

/// Watches loyalty programs for the current commerce owner.
@riverpod
Stream<List<LoyaltyProgram>> commercePrograms(Ref ref) {
  final commerce = ref.watch(currentCommerceProvider);
  if (commerce == null) return Stream.value([]);

  if (commerce.id == 'mock_commerce_test_id') {
    return Stream.value([
      LoyaltyProgram(
        id: 'mock_program_test_id',
        commerceId: 'mock_commerce_test_id',
        name: 'Programa VIP (Mock)',
        description: 'Programa generado para entorno de desarrollo',
        pointsPerUnit: 1,
        stampAmount: 10,
        stampIcon: 'star',
        brandColor: '#FFD700',
        isActive: true,
        createdAt: DateTime.now(),
        rewards: [
          const Reward(
            id: 'mock_reward_1',
            programId: 'mock_program_test_id',
            name: 'Café Gratis',
            description: 'Canjea 10 puntos por un café.',
            pointsCost: 10,
            stock: -1,
            isActive: true,
          ),
        ],
      ),
    ]);
  }

  final firestore = getIt<FirebaseFirestore>();

  return firestore
      .collection('loyalty_programs')
      .where('commerce_id', isEqualTo: commerce.id)
      // .orderBy('created_at', descending: true)  // Temporarily removed to avoid composite index requirement
      .snapshots()
      .asyncMap((snap) async {
        final programs = <LoyaltyProgram>[];
        for (final doc in snap.docs) {
          final data = doc.data();
          final rewardsList = (data['rewards'] as List<dynamic>? ?? [])
              .map((r) {
                final rd = r as Map<String, dynamic>;
                return Reward(
                  id: rd['id'] as String? ?? rd['name'] as String? ?? '',
                  programId: doc.id,
                  name: rd['name'] as String? ?? '',
                  description: rd['description'] as String? ?? '',
                  pointsCost: (rd['points_cost'] as num?)?.toInt() ?? 0,
                  stock: (rd['stock'] as num?)?.toInt() ?? -1,
                  isActive: rd['is_active'] as bool? ?? true,
                  imageUrl: rd['image_url'] as String?,
                );
              })
              .where((r) => r.isActive)
              .toList();

          programs.add(
            LoyaltyProgram(
              id: doc.id,
              commerceId: data['commerce_id'] as String? ?? '',
              name: data['name'] as String? ?? '',
              description: data['description'] as String? ?? '',
              pointsPerUnit: data['points_per_unit'] as int? ?? 1,
              rewards: rewardsList,
              isActive: data['is_active'] as bool? ?? true,
              createdAt: data['created_at'] is Timestamp
                  ? (data['created_at'] as Timestamp).toDate()
                  : data['created_at'] is String
                  ? DateTime.tryParse(data['created_at'] as String) ??
                        DateTime.now()
                  : DateTime.now(),
              logoUrl: data['logo_url'] as String?,
              stampAmount: data['stamp_amount'] as int? ?? 10,
              stampIcon: data['stamp_icon'] as String?,
              brandColor: data['brand_color'] as String?,
            ),
          );
        }
        // In-memory sort to substitute the removed orderBy
        programs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return programs;
      })
      .handleError((error) {
        AppLogger.e(
          'LoyaltyProgramNotifier',
          'Error on commercePrograms snapshot',
          error,
        );
        return <LoyaltyProgram>[];
      });
}

/// Watches active programs available to clients for a specific commerce.
@riverpod
Stream<List<LoyaltyProgram>> activePrograms(Ref ref) {
  final authState = ref.watch(authProvider);
  final user = authState.asData?.value;
  if (user == null) return Stream.value([]);

  if (user.id == 'mock_client_test_id') {
    return Stream.value([
      LoyaltyProgram(
        id: 'mock_program_test_id',
        commerceId: 'mock_commerce_test_id',
        name: 'Programa VIP (Mock)',
        description: 'Programa de prueba para Clientes',
        pointsPerUnit: 1,
        stampAmount: 10,
        stampIcon: 'star',
        brandColor: '#FFD700',
        isActive: true,
        createdAt: DateTime.now(),
        rewards: [
          const Reward(
            id: 'mock_reward_1',
            programId: 'mock_program_test_id',
            name: 'Café Gratis',
            description: 'Canjea 10 sellos',
            pointsCost: 10,
            stock: -1,
            isActive: true,
          ),
        ],
      ),
      LoyaltyProgram(
        id: 'mock_program_test_id_2',
        commerceId: 'mock_commerce_test_id_2',
        name: 'Gimnasio Fit+ (Mock)',
        description: 'Acumula entrenamientos',
        pointsPerUnit: 5,
        stampAmount: 20,
        stampIcon: 'fitness_center',
        brandColor: '#4CAF50',
        isActive: true,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
        rewards: [
          const Reward(
            id: 'mock_reward_2',
            programId: 'mock_program_test_id_2',
            name: 'Botella de Agua',
            description: 'Canjea 20 sellos',
            pointsCost: 20,
            stock: -1,
            isActive: true,
          ),
        ],
      ),
    ]);
  }

  final firestore = getIt<FirebaseFirestore>();

  return firestore
      .collection('loyalty_programs')
      .where('is_active', isEqualTo: true)
      .snapshots()
      .asyncMap((snap) async {
        final programs = <LoyaltyProgram>[];
        for (final doc in snap.docs) {
          final data = doc.data();

          final rewardsList = (data['rewards'] as List<dynamic>? ?? [])
              .map((r) {
                final rd = r as Map<String, dynamic>;
                return Reward(
                  id: rd['id'] as String? ?? rd['name'] as String? ?? '',
                  programId: doc.id,
                  name: rd['name'] as String? ?? '',
                  description: rd['description'] as String? ?? '',
                  pointsCost: (rd['points_cost'] as num?)?.toInt() ?? 0,
                  stock: (rd['stock'] as num?)?.toInt() ?? -1,
                  isActive: rd['is_active'] as bool? ?? true,
                  imageUrl: rd['image_url'] as String?,
                );
              })
              .where((r) => r.isActive)
              .toList();

          programs.add(
            LoyaltyProgram(
              id: doc.id,
              commerceId: data['commerce_id'] as String? ?? '',
              name: data['name'] as String? ?? '',
              description: data['description'] as String? ?? '',
              pointsPerUnit: data['points_per_unit'] as int? ?? 1,
              rewards: rewardsList,
              isActive: true,
              createdAt: data['created_at'] is Timestamp
                  ? (data['created_at'] as Timestamp).toDate()
                  : data['created_at'] is String
                  ? DateTime.tryParse(data['created_at'] as String) ??
                        DateTime.now()
                  : DateTime.now(),
              logoUrl: data['logo_url'] as String?,
              stampAmount: data['stamp_amount'] as int? ?? 10,
              stampIcon: data['stamp_icon'] as String?,
              brandColor: data['brand_color'] as String?,
            ),
          );
        }
        return programs;
      })
      .handleError((error) {
        AppLogger.e(
          'LoyaltyProgramNotifier',
          'Error measuring activePrograms',
          error,
        );
        return <LoyaltyProgram>[];
      });
}
