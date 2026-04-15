// lib/core/services/surprise_gift_evaluator.dart
// ─────────────────────────────────────────────────────────────────────────────
// Stateless service that evaluates whether any SurpriseGift should fire
// given the state of a client's transaction history with a specific commerce.
//
// Called after each 'earn' transaction to detect match conditions.
// Returns the first matching gift (if any). The caller is responsible
// for writing the ReceivedGift to Firestore and showing the overlay.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';

class SurpriseGiftEvaluator {
  const SurpriseGiftEvaluator();

  /// Evaluates all active gifts against the client's history.
  ///
  /// [settings]       — the commerce's GamificationSettings (with gift rules).
  /// [clientHistory]  — ALL past transactions for this client at this commerce.
  /// [justEarned]     — the transaction that just happened (the trigger event).
  /// [clientBirthDate]— optional, required for [SurpriseTrigger.birthdayWeek].
  /// [tierUpgraded]   — true if this earn event caused a tier upgrade.
  ///
  /// Returns the first matching [SurpriseGift], or null if none match.
  SurpriseGift? evaluate({
    required GamificationSettings settings,
    required List<LoyaltyTransaction> clientHistory,
    required LoyaltyTransaction justEarned,
    DateTime? clientBirthDate,
    bool tierUpgraded = false,
  }) {
    final now = DateTime.now();
    final earnHistory = clientHistory
        .where((t) => t.type == TransactionType.earn)
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // Total earn visits BEFORE this one
    final visitsBefore = earnHistory
        .where((t) => t.id != justEarned.id)
        .length;
    // Total visits including this one
    final totalVisits = visitsBefore + 1;

    final isFirstEver = visitsBefore == 0;

    for (final gift in settings.activeGifts) {
      final fires = _matches(
        gift: gift,
        now: now,
        totalVisits: totalVisits,
        isFirstEver: isFirstEver,
        tierUpgraded: tierUpgraded,
        clientBirthDate: clientBirthDate,
        clientHistory: clientHistory,
        justEarned: justEarned,
      );
      if (fires) return gift;
    }
    return null;
  }

  bool _matches({
    required SurpriseGift gift,
    required DateTime now,
    required int totalVisits,
    required bool isFirstEver,
    required bool tierUpgraded,
    required DateTime? clientBirthDate,
    required List<LoyaltyTransaction> clientHistory,
    required LoyaltyTransaction justEarned,
  }) {
    switch (gift.trigger) {
      case SurpriseTrigger.nextStamp:
        // Fires once (only if history had 0 earn events before this one).
        // Intended to be used per-client by the merchant; after firing it
        // should be disabled from the config panel.
        return isFirstEver == false; // fires on any next stamp (merchant resets manually)

      case SurpriseTrigger.firstVisitEver:
        return isFirstEver;

      case SurpriseTrigger.everyNVisits:
        final n = gift.triggerValue;
        if (n == null || n <= 0) return false;
        return totalVisits % n == 0;

      case SurpriseTrigger.tierUpgrade:
        return tierUpgraded;

      case SurpriseTrigger.stampCardComplete:
        // A stamp card completion is modeled as a 'redeem' transaction
        // immediately preceding the earn. Check if last non-current tx is redeem.
        final prev = clientHistory
            .where((t) => t.id != justEarned.id)
            .toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        if (prev.isEmpty) return false;
        return prev.first.type == TransactionType.redeem;

      case SurpriseTrigger.birthdayWeek:
        if (clientBirthDate == null) return false;
        final birthday = DateTime(now.year, clientBirthDate.month, clientBirthDate.day);
        final diff = now.difference(birthday).inDays.abs();
        // Within 3 days before or after birthday
        return diff <= 3;

      case SurpriseTrigger.limitedTime:
        // isCurrentlyActive already checks activeUntil, so if we arrive here
        // the time window is valid. Fire on every qualifying scan.
        return true;
    }
  }

  /// Computes the expiry date for a received gift instance.
  DateTime computeExpiry(SurpriseGift gift, DateTime receivedAt) =>
      receivedAt.add(Duration(days: gift.giftValidDays));
}
