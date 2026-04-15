import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/domain/entities/achievement.dart';
import 'package:fidelidapp/domain/entities/client_notification.dart';
// lib/presentation/viewmodels/animation/animation_observer.dart
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/viewmodels/animation/animation_trigger_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/client/client_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/gamification/gamification_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/notification/notification_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'animation_observer.g.dart';

@riverpod
class AnimationObserver extends _$AnimationObserver {
  final Set<String> _seenTransactionIds = {};
  String? _lastGlobalTier;
  final Map<String, String> _lastCommerceTiers = {};

  Future<void> _unlockAchievementIfMissing(
    String achievementId,
    String? clientId,
  ) async {
    if (clientId == null) return;
    final client = ref.read(currentClientProvider).asData?.value;
    if (client == null) return;

    if (!client.unlockedAchievements.contains(achievementId)) {
      final ach = Achievement.getById(achievementId);
      if (ach != null) {
        ref
            .read(animationTriggerProvider.notifier)
            .triggerAchievement(ach.title);

        try {
          await FirebaseFirestore.instance
              .collection('clients')
              .doc(client.id)
              .update({
                'unlocked_achievements': FieldValue.arrayUnion([achievementId]),
              });

          // Trigger Notification
          await ref
              .read(clientNotificationsProvider.notifier)
              .addNotification(
                title: '¡Nuevo Hito Desbloqueado!',
                body: 'Has ganado la medalla: ${ach.title}',
                type: NotificationType.achievement,
                relatedId: achievementId,
              );
        } catch (_) {}
      }
    }
  }

  void _evaluateAchievements() {
    final client = ref.read(currentClientProvider).asData?.value;
    final transactions =
        ref.read(clientTransactionsProvider).asData?.value ?? [];
    final progresses =
        ref.read(clientProgressStreamProvider).asData?.value ?? [];

    if (client == null) return;

    final uId = client.id;
    final earnTxs = transactions
        .where((t) => t.type == TransactionType.earn)
        .toList();
    final redeemTxs = transactions
        .where((t) => t.type == TransactionType.redeem)
        .toList();
    final totalStampsEver = earnTxs.fold<int>(0, (sum, t) => sum + t.points);

    // ── 1. Primeros Pasos ──
    if (earnTxs.isNotEmpty) _unlockAchievementIfMissing('rompehielo', uId);
    if (progresses.isNotEmpty) _unlockAchievementIfMissing('curioso', uId);
    if (progresses.length >= 3) _unlockAchievementIfMissing('explorador', uId);
    if (progresses.length >= 5) _unlockAchievementIfMissing('decidido', uId);
    if (redeemTxs.isNotEmpty) _unlockAchievementIfMissing('primer_canje', uId);
    if (client.tier.index >= 1) {
      _unlockAchievementIfMissing('perfil_explorador', uId);
    }

    // ── 2. Consistencia y Rachas ──
    final maxStreak = progresses.fold<int>(
      0,
      (m, p) => p.currentStreak > m ? p.currentStreak : m,
    );
    if (maxStreak >= 2) _unlockAchievementIfMissing('racha_chispa', uId);
    if (maxStreak >= 5) _unlockAchievementIfMissing('racha_fuego', uId);
    if (maxStreak >= 10) _unlockAchievementIfMissing('racha_volcan', uId);

    // Time-based checks (Optimized: only check latest transaction)
    if (earnTxs.isNotEmpty) {
      final latestEarn = earnTxs.first.timestamp;

      final hour = latestEarn.hour;
      if (hour < 10) _unlockAchievementIfMissing('madrugador', uId);
      if (hour >= 21) _unlockAchievementIfMissing('buho', uId);

      // Doble o nada (2 scans on same day)
      if (earnTxs.length >= 2) {
        final t1 = earnTxs[0].timestamp;
        final t2 = earnTxs[1].timestamp;
        if (t1.year == t2.year && t1.month == t2.month && t1.day == t2.day) {
          _unlockAchievementIfMissing('doble_nada', uId);
        }

        // Reloj Suizo: Misma hora, distinto día (checking recent pairs)
        for (var i = 0; i < earnTxs.length - 1; i++) {
          final a = earnTxs[i].timestamp;
          final b = earnTxs[i + 1].timestamp;
          if (a.hour == b.hour && (a.day != b.day || a.month != b.month)) {
            _unlockAchievementIfMissing('reloj_suizo', uId);
            break;
          }
        }
      }
    }

    // Fin de semana: "Realiza un canjeo un sábado o domingo"
    if (redeemTxs.isNotEmpty) {
      final latestRedeem = redeemTxs.first.timestamp;
      if (latestRedeem.weekday == DateTime.saturday ||
          latestRedeem.weekday == DateTime.sunday) {
        _unlockAchievementIfMissing('fin_semana', uId);
      }
    }

    // ── 3. Acumulación de Sellos ──
    if (totalStampsEver >= 10) {
      _unlockAchievementIfMissing('coleccionista', uId);
    }
    if (totalStampsEver >= 50) _unlockAchievementIfMissing('fanatico', uId);
    if (totalStampsEver >= 100) {
      _unlockAchievementIfMissing('leyenda_viva', uId);
    }
    if (totalStampsEver >= 250) {
      _unlockAchievementIfMissing('dedos_magicos', uId);
    }
    if (redeemTxs.length >= 10) {
      _unlockAchievementIfMissing('comprador_compulsivo', uId);
    }

    // Mitad de camino: any progress with 5 stamps
    if (progresses.any((p) => p.currentStamps >= 5)) {
      _unlockAchievementIfMissing('mitad_camino', uId);
    }

    // ── 4. Lealtad a Locales ──
    final diamondCount = progresses
        .where((p) => p.currentTier.name == 'diamond')
        .length;
    if (diamondCount >= 1) _unlockAchievementIfMissing('local_confianza', uId);
    if (diamondCount >= 3) _unlockAchievementIfMissing('vecino_ejemplar', uId);

    final maxLocalRedeems = progresses.fold<int>(
      0,
      (m, p) => p.redemptionsCount > m ? p.redemptionsCount : m,
    );
    if (maxLocalRedeems >= 5) _unlockAchievementIfMissing('sediento', uId);
    if (maxLocalRedeems >= 20) _unlockAchievementIfMissing('devastador', uId);

    final streaksOf5Count = progresses
        .where((p) => p.currentStreak >= 5)
        .length;
    if (streaksOf5Count >= 2) _unlockAchievementIfMissing('amor_ciego', uId);

    final maxExp = progresses.fold<int>(
      0,
      (m, p) => p.totalExp > m ? p.totalExp : m,
    );
    if (maxExp >= 300) _unlockAchievementIfMissing('rey_barrio', uId);

    // ── 5. Eventos y Nivel Global ──
    if (client.tier.index >= 2) {
      _unlockAchievementIfMissing('rango_elite', uId);
    }
    if (client.tier.index >= 3) {
      _unlockAchievementIfMissing('rango_inmortal', uId);
    }
    if (client.tier.index >= 5) {
      _unlockAchievementIfMissing('rango_suprema', uId);
    }
    if (client.totalPoints >= 10000) {
      _unlockAchievementIfMissing('centurion', uId);
    }
  }

  @override
  void build() {
    // Watch transactions
    ref.listen(clientTransactionsProvider, (previous, next) {
      final transactions = next.asData?.value ?? [];
      if (transactions.isEmpty) return;

      final latest = transactions.first;
      if (_seenTransactionIds.contains(latest.id)) return;

      final diff = DateTime.now().difference(latest.timestamp);
      if (diff.inSeconds > 30) {
        _seenTransactionIds.add(latest.id);
        return;
      }

      _seenTransactionIds.add(latest.id);

      if (latest.type == TransactionType.earn) {
        ref.read(animationTriggerProvider.notifier).triggerStamp();

        // Trigger Notification for purchase (stamp earned)
        ref.read(clientNotificationsProvider.notifier).addNotification(
          title: '¡Sello Acumulado!',
          body: 'Has recibido un nuevo sello en: ${latest.description}',
          type: NotificationType.global, // Or specific type
          relatedId: latest.id,
        );
      } else if (latest.type == TransactionType.redeem) {
        ref.read(animationTriggerProvider.notifier).triggerReward();

        // Trigger Notification for redemption
        ref
            .read(clientNotificationsProvider.notifier)
            .addNotification(
              title: '¡Premio Canjeado!',
              body: 'Has canjeado con éxito: ${latest.description}',
              type: NotificationType.reward,
              relatedId: latest.id,
            );
      } else if (latest.type == TransactionType.surprise) {
        // Surprise Gift handling
        ref.read(animationTriggerProvider.notifier).triggerReward(); // Reuse reward animation or create new one

        ref.read(clientNotificationsProvider.notifier).addNotification(
          title: '🎁 ¡Regalo Sorpresa!',
          body: 'Has recibido un regalo: ${latest.description}',
          type: NotificationType.surprise,
          relatedId: latest.id,
        );
      } else if (latest.type == TransactionType.donation) {
        // Donation handling
        ref.read(clientNotificationsProvider.notifier).addNotification(
          title: '🤝 ¡Donación Realizada!',
          body: 'Has donado puntos a: ${latest.description}',
          type: NotificationType.donation,
          relatedId: latest.id,
        );
      }

      // Check achievements after a rapid state shift
      Future.delayed(
        const Duration(milliseconds: 500),
        _evaluateAchievements,
      );
    });

    // Watch global level up
    ref.listen(currentClientProvider, (previous, next) {
      final client = next.asData?.value;
      if (client == null) return;

      final currentTier = client.tier.name;
      if (_lastGlobalTier != null && _lastGlobalTier != currentTier) {
        ref
            .read(animationTriggerProvider.notifier)
            .triggerLevelUp('Global: $currentTier');

        // Trigger Notification
        ref
            .read(clientNotificationsProvider.notifier)
            .addNotification(
              title: '¡Subida de Nivel Global!',
              body: 'Ahora eres rango $currentTier',
              type: NotificationType.levelUpGlobal,
            );

        _evaluateAchievements();
      }
      _lastGlobalTier = currentTier;
    });

    // Watch commerce-specific level up
    ref.listen(clientProgressStreamProvider, (previous, next) {
      final progresses = next.asData?.value ?? [];
      for (final p in progresses) {
        final currentTier = p.currentTier.name;
        final lastTier = _lastCommerceTiers[p.commerceId];

        if (lastTier != null && lastTier != currentTier) {
          ref
              .read(animationTriggerProvider.notifier)
              .triggerLevelUp('Local: $currentTier');

          // Trigger Notification
          ref
              .read(clientNotificationsProvider.notifier)
              .addNotification(
                title: '¡Nuevo Nivel en Comercio!',
                body: 'Has subido a nivel $currentTier en el local.',
                type: NotificationType.levelUpLocal,
                relatedId: p.commerceId,
              );

          _evaluateAchievements();
        }
        _lastCommerceTiers[p.commerceId] = currentTier;
      }
    });
  }
}
