// lib/presentation/viewmodels/transaction/transaction_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Riverpod providers for transaction history.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/data/models/transaction_dto.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'transaction_notifier.g.dart';

/// Watches the last 50 transactions for the logged-in client.
@riverpod
Stream<List<LoyaltyTransaction>> clientTransactions(Ref ref) async* {
  final authState = ref.watch(authProvider);
  final user = authState.asData?.value;
  if (user == null || !user.isClient) {
    yield [];
    return;
  }

  final firestore = getIt<FirebaseFirestore>();

  try {
    final stream = firestore
        .collection('transactions')
        .where('client_id', isEqualTo: user.id)
        .limit(50)
        .snapshots();

    await for (final snap in stream) {
      final transactions = snap.docs.map((doc) {
        return TransactionDto.fromJson({
          ...doc.data(),
          'id': doc.id,
        }).toEntity();
      }).toList();
      
      transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      yield transactions;
    }
  } catch (e, st) {
    AppLogger.e('TransactionNotifier', 'Error in clientTransactions', e, st);
    yield [];
  }
}

/// Watches the last 100 transactions for the current commerce owner.
@riverpod
Stream<List<LoyaltyTransaction>> commerceTransactions(Ref ref) async* {
  final commerce = ref.watch(currentCommerceProvider);
  if (commerce == null) {
    yield [];
    return;
  }

  if (commerce.id == 'mock_commerce_test_id') {
    // Generate the same rich dataset as DataSeeder directly in memory
    final now = DateTime.now();
    final mockClients = [
      'ALEXA99', 'BRUNO21', 'CARLA55', 'DIEGO88', 'ELENA12',
      'FABIO34', 'GABRI77', 'HILDA44', 'IGORX91', 'JULIA22',
      'KEVIN66', 'LUCIA33',
    ];
    final List<LoyaltyTransaction> mockTransactions = [];
    final random = math.Random(1234);

    for (int i = 0; i < 80; i++) {
      final txId = 'mock_tx_${now.millisecondsSinceEpoch}_$i';
      final rawRandom = random.nextDouble();
      final daysAgo = (rawRandom * rawRandom * 14).toInt();
      final txDate = now.subtract(Duration(days: daysAgo, hours: random.nextInt(24)));
      final isRedeem = random.nextInt(5) == 0;
      final clientId = mockClients[random.nextInt(mockClients.length)];

      mockTransactions.add(
        LoyaltyTransaction(
          id: txId,
          clientId: clientId,
          commerceId: commerce.id,
          programId: 'mock_program_test_id',
          type: isRedeem ? TransactionType.redeem : TransactionType.earn,
          points: isRedeem ? -20 : 10,
          description: isRedeem ? 'Canje de Recompensa (-20 pts)' : 'Visita de Compra (+10 pts)',
          timestamp: txDate,
        ),
      );
    }
    mockTransactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    yield mockTransactions;
    return;
  }

  final firestore = getIt<FirebaseFirestore>();

  try {
    final stream = firestore
        .collection('transactions')
        .where('commerce_id', isEqualTo: commerce.id)
        .limit(100)
        .snapshots();

    await for (final snap in stream) {
      final transactions = snap.docs.map((doc) {
        return TransactionDto.fromJson({
          ...doc.data(),
          'id': doc.id,
        }).toEntity();
      }).toList();
      
      transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      yield transactions;
    }
  } catch (e, st) {
    AppLogger.e('TransactionNotifier', 'Error in commerceTransactions', e, st);
    yield [];
  }
}

/// Watches the last 30 transactions for the logged-in client in a specific commerce.
@riverpod
Stream<List<LoyaltyTransaction>> clientCommerceTransactions(Ref ref, String commerceId) async* {
  final authState = ref.watch(authProvider);
  final user = authState.asData?.value;
  if (user == null || !user.isClient) {
    yield [];
    return;
  }

  final firestore = getIt<FirebaseFirestore>();

  try {
    final stream = firestore
        .collection('transactions')
        .where('client_id', isEqualTo: user.id)
        .where('commerce_id', isEqualTo: commerceId)
        .limit(30)
        .snapshots();

    await for (final snap in stream) {
      final transactions = snap.docs.map((doc) {
        return TransactionDto.fromJson({
          ...doc.data(),
          'id': doc.id,
        }).toEntity();
      }).toList();
      
      transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      yield transactions;
    }
  } catch (e, st) {
    AppLogger.e('TransactionNotifier', 'Error in clientCommerceTransactions', e, st);
    yield [];
  }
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
