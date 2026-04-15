// lib/presentation/viewmodels/transaction/transaction_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Riverpod providers for transaction history.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'transaction_notifier.g.dart';

/// Watches the last 50 transactions for the logged-in client.
@riverpod
Stream<List<LoyaltyTransaction>> clientTransactions(Ref ref) {
  final authState = ref.watch(authProvider);
  final user = authState.asData?.value;
  if (user == null || !user.isClient) return Stream.value([]);

  final firestore = getIt<FirebaseFirestore>();

  return firestore
      .collection('transactions')
      .where('client_id', isEqualTo: user.id)
      .orderBy('created_at', descending: true)
      .limit(50)
      .snapshots()
      .map((snap) {
        final list = snap.docs.map((doc) {
          final data = doc.data();
          return LoyaltyTransaction(
            id: doc.id,
            clientId: data['client_id'] as String,
            commerceId: data['commerce_id'] as String,
            programId: data['program_id'] as String? ?? '',
            type: TransactionType.fromString(data['type'] as String? ?? 'earn'),
            points: (data['points'] as num).toInt(),
            description: data['description'] as String? ?? '',
            timestamp:
                (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
            rewardId: data['reward_id'] as String?,
          );
        }).toList();
        return list;
      })
      .handleError((error) {
        AppLogger.e(
          'TransactionNotifier',
          'Error measuring clientTransactions',
          error,
        );
        return <LoyaltyTransaction>[];
      });
}

/// Watches the last 100 transactions for the current commerce owner.
@riverpod
Stream<List<LoyaltyTransaction>> commerceTransactions(Ref ref) {
  final commerce = ref.watch(currentCommerceProvider);
  if (commerce == null) return Stream.value([]);

  if (commerce.id == 'mock_commerce_test_id') {
    // Generate the same rich dataset as DataSeeder directly in memory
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
    final List<LoyaltyTransaction> mockTransactions = [];
    final random = math.Random(
      1234,
    ); // Pseudo-random seed to keep it stable per generation

    for (int i = 0; i < 80; i++) {
      final txId = 'mock_tx_${now.millisecondsSinceEpoch}_$i';

      // Random generation weighted towards recent days
      final rawRandom = random.nextDouble();
      final daysAgo = (rawRandom * rawRandom * 14).toInt();

      final txDate = now.subtract(
        Duration(days: daysAgo, hours: random.nextInt(24)),
      );
      final isRedeem = random.nextInt(5) == 0; // 20% chance of redeem
      final clientId = mockClients[random.nextInt(mockClients.length)];

      mockTransactions.add(
        LoyaltyTransaction(
          id: txId,
          clientId: clientId,
          commerceId: commerce.id,
          programId: 'mock_program_test_id',
          type: isRedeem ? TransactionType.redeem : TransactionType.earn,
          points: isRedeem ? -20 : 10,
          description: isRedeem
              ? 'Canje de Recompensa (-20 pts)'
              : 'Visita de Compra (+10 pts)',
          timestamp: txDate,
        ),
      );
    }

    // Sort transactions by descending date
    mockTransactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return Stream.value(mockTransactions);
  }

  final firestore = getIt<FirebaseFirestore>();

  return firestore
      .collection('transactions')
      .where('commerce_id', isEqualTo: commerce.id)
      .orderBy('created_at', descending: true)
      .limit(100)
      .snapshots()
      .map((snap) {
        final list = snap.docs.map((doc) {
          final data = doc.data();
          return LoyaltyTransaction(
            id: doc.id,
            clientId: data['client_id'] as String,
            commerceId: data['commerce_id'] as String,
            programId: data['program_id'] as String? ?? '',
            type: TransactionType.fromString(data['type'] as String? ?? 'earn'),
            points: (data['points'] as num).toInt(),
            description: data['description'] as String? ?? '',
            timestamp:
                (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
            rewardId: data['reward_id'] as String?,
          );
        }).toList();
        return list;
      })
      .handleError((error) {
        AppLogger.e(
          'TransactionNotifier',
          'Error measuring commerceTransactions',
          error,
        );
        return <LoyaltyTransaction>[];
      });
}

/// Watches the last 30 transactions for the logged-in client in a specific commerce.
@riverpod
Stream<List<LoyaltyTransaction>> clientCommerceTransactions(
  Ref ref,
  String commerceId,
) {
  final authState = ref.watch(authProvider);
  final user = authState.asData?.value;
  if (user == null || !user.isClient) return Stream.value([]);

  final firestore = getIt<FirebaseFirestore>();

  return firestore
      .collection('transactions')
      .where('client_id', isEqualTo: user.id)
      .where('commerce_id', isEqualTo: commerceId)
      .orderBy('created_at', descending: true)
      .limit(30)
      .snapshots()
      .map((snap) {
        return snap.docs.map((doc) {
          final data = doc.data();
          return LoyaltyTransaction(
            id: doc.id,
            clientId: data['client_id'] as String,
            commerceId: data['commerce_id'] as String,
            programId: data['program_id'] as String? ?? '',
            type: TransactionType.fromString(data['type'] as String? ?? 'earn'),
            points: (data['points'] as num).toInt(),
            description: data['description'] as String? ?? '',
            timestamp:
                (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
            rewardId: data['reward_id'] as String?,
          );
        }).toList();
      })
      .handleError((error) {
        AppLogger.e(
          'TransactionNotifier',
          'Error measuring clientCommerceTransactions',
          error,
        );
        return <LoyaltyTransaction>[];
      });
}

/// Provider that calculates summary metrics for the current commerce.
@riverpod
AsyncValue<CommerceMetrics> commerceMetrics(Ref ref) {
  final txAsync = ref.watch(commerceTransactionsProvider);
  return txAsync.whenData((transactions) {
    int earned = 0;
    int redeemed = 0;
    final Map<String, int> dailyCount = {};
    final Map<String, int> rewardPopularity = {};

    for (final tx in transactions) {
      if (tx.type == TransactionType.earn) {
        earned += tx.points;
      } else {
        redeemed += tx.points.abs();
        if (tx.description.isNotEmpty) {
          rewardPopularity[tx.description] =
              (rewardPopularity[tx.description] ?? 0) + 1;
        }
      }

      final dateKey = DateFormat('yyyy-MM-dd').format(tx.timestamp);
      dailyCount[dateKey] = (dailyCount[dateKey] ?? 0) + 1;
    }

    return CommerceMetrics(
      totalEarned: earned,
      totalRedeemed: redeemed,
      dailyTransactions: dailyCount,
      rewardPopularity: rewardPopularity,
    );
  });
}

class CommerceMetrics {

  CommerceMetrics({
    required this.totalEarned,
    required this.totalRedeemed,
    required this.dailyTransactions,
    required this.rewardPopularity,
  });
  final int totalEarned;
  final int totalRedeemed;
  final Map<String, int> dailyTransactions;
  final Map<String, int> rewardPopularity;
}
