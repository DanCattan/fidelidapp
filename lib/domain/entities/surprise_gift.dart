// lib/domain/entities/surprise_gift.dart
// ─────────────────────────────────────────────────────────────────────────────
// Defines a merchant-configured Surprise Gift with its trigger condition,
// expiry, and display metadata. These gifts do NOT grant EXP or count as
// redemptions — they are a 100% merchant-funded delight mechanism.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:collection/collection.dart';

/// Conditions that can fire a Surprise Gift.
enum SurpriseTrigger {
  /// On the very next stamp scan of a specific client.
  nextStamp,

  /// Every N-th visit (earnVisit count divisible by [triggerValue]).
  everyNVisits,

  /// When the client upgrades their local or global tier.
  tierUpgrade,

  /// When the client completes a full stamp card.
  stampCardComplete,

  /// During the birthday week of the client (requires birth date on profile).
  birthdayWeek,

  /// The very first time this client ever visits this commerce.
  firstVisitEver,

  /// Active for a limited time window — from now until [activeUntil].
  /// Every qualifying scan during the window receives the gift.
  limitedTime,
}

extension SurpriseTriggerX on SurpriseTrigger {
  String get label {
    switch (this) {
      case SurpriseTrigger.nextStamp:       return 'Próximo sello';
      case SurpriseTrigger.everyNVisits:    return 'Cada N visitas';
      case SurpriseTrigger.tierUpgrade:     return 'Al subir de nivel';
      case SurpriseTrigger.stampCardComplete: return 'Al completar tarjeta';
      case SurpriseTrigger.birthdayWeek:    return 'Semana de cumpleaños';
      case SurpriseTrigger.firstVisitEver:  return 'Primera visita';
      case SurpriseTrigger.limitedTime:     return 'Tiempo limitado';
    }
  }

  String get description {
    switch (this) {
      case SurpriseTrigger.nextStamp:
        return 'Se entrega en el próximo sello del cliente seleccionado.';
      case SurpriseTrigger.everyNVisits:
        return 'Se entrega cada vez que el cliente acumula N visitas.';
      case SurpriseTrigger.tierUpgrade:
        return 'Se entrega cuando el cliente sube de nivel en este local.';
      case SurpriseTrigger.stampCardComplete:
        return 'Se entrega al completar una tarjeta de sellos.';
      case SurpriseTrigger.birthdayWeek:
        return 'Se entrega durante los 7 días de cumpleaños del cliente.';
      case SurpriseTrigger.firstVisitEver:
        return 'Se entrega la primera vez que el cliente visita este local.';
      case SurpriseTrigger.limitedTime:
        return 'Activo durante un período de tiempo definido por el comercio.';
    }
  }

  bool get requiresValue =>
      this == SurpriseTrigger.everyNVisits;

  bool get requiresTimeWindow =>
      this == SurpriseTrigger.limitedTime;

  static SurpriseTrigger fromString(String s) =>
      SurpriseTrigger.values.firstWhereOrNull((e) => e.name == s) ??
      SurpriseTrigger.nextStamp;
}

/// A single merchant-configured Surprise Gift rule.
class SurpriseGift {

  factory SurpriseGift.fromJson(Map<String, dynamic> json) => SurpriseGift(
    id: json['id'] as String,
    name: json['name'] as String,
    trigger: SurpriseTriggerX.fromString(json['trigger'] as String? ?? ''),
    triggerValue: json['trigger_value'] as int?,
    isEnabled: json['is_enabled'] as bool? ?? true,
    activeUntil: json['active_until'] != null
        ? DateTime.tryParse(json['active_until'] as String)
        : null,
    giftValidDays: json['gift_valid_days'] as int? ?? 7,
  );
  const SurpriseGift({
    required this.id,
    required this.name,
    required this.trigger,
    this.triggerValue,
    this.isEnabled = true,
    this.activeUntil,
    this.giftValidDays = 7,
  });

  /// Unique ID (UUID v4).
  final String id;

  /// Merchant-chosen display name, e.g. "Café gratis", "2x sellos".
  final String name;

  /// What fires this gift.
  final SurpriseTrigger trigger;

  /// Required only when trigger == [SurpriseTrigger.everyNVisits].
  /// Represents the "N" in "every N visits".
  final int? triggerValue;

  /// Whether this gift rule is currently active.
  final bool isEnabled;

  /// Required only when trigger == [SurpriseTrigger.limitedTime].
  /// The gift rule stops firing after this DateTime.
  final DateTime? activeUntil;

  /// How many days the client has to claim this gift after receiving it.
  /// Defaults to 7 days.
  final int giftValidDays;

  /// Returns true if this gift rule is still within its valid window.
  bool get isCurrentlyActive {
    if (!isEnabled) return false;
    if (trigger == SurpriseTrigger.limitedTime && activeUntil != null) {
      return DateTime.now().isBefore(activeUntil!);
    }
    return true;
  }

  SurpriseGift copyWith({
    String? id,
    String? name,
    SurpriseTrigger? trigger,
    int? triggerValue,
    bool? isEnabled,
    DateTime? activeUntil,
    int? giftValidDays,
  }) {
    return SurpriseGift(
      id: id ?? this.id,
      name: name ?? this.name,
      trigger: trigger ?? this.trigger,
      triggerValue: triggerValue ?? this.triggerValue,
      isEnabled: isEnabled ?? this.isEnabled,
      activeUntil: activeUntil ?? this.activeUntil,
      giftValidDays: giftValidDays ?? this.giftValidDays,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'trigger': trigger.name,
    if (triggerValue != null) 'trigger_value': triggerValue,
    'is_enabled': isEnabled,
    if (activeUntil != null) 'active_until': activeUntil!.toIso8601String(),
    'gift_valid_days': giftValidDays,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SurpriseGift &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          trigger == other.trigger &&
          triggerValue == other.triggerValue &&
          isEnabled == other.isEnabled &&
          activeUntil == other.activeUntil &&
          giftValidDays == other.giftValidDays;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      trigger.hashCode ^
      triggerValue.hashCode ^
      isEnabled.hashCode ^
      activeUntil.hashCode ^
      giftValidDays.hashCode;
}

/// A received gift instance for a specific client.
/// Written to Firestore as a sub-document: clients/{id}/gifts/{giftId}
class ReceivedGift {

  factory ReceivedGift.fromJson(String docId, Map<String, dynamic> json) =>
      ReceivedGift(
        id: docId,
        commerceId: json['commerce_id'] as String,
        commerceName: json['commerce_name'] as String? ?? '',
        giftName: json['gift_name'] as String,
        receivedAt: DateTime.parse(json['received_at'] as String),
        expiresAt: DateTime.parse(json['expires_at'] as String),
      );
  const ReceivedGift({
    required this.id,
    required this.commerceId,
    required this.commerceName,
    required this.giftName,
    required this.receivedAt,
    required this.expiresAt,
  });

  final String id;
  final String commerceId;
  final String commerceName;
  final String giftName;
  final DateTime receivedAt;

  /// When this specific instance expires (receivedAt + giftValidDays).
  final DateTime expiresAt;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Map<String, dynamic> toJson() => {
    'commerce_id': commerceId,
    'commerce_name': commerceName,
    'gift_name': giftName,
    'received_at': receivedAt.toIso8601String(),
    'expires_at': expiresAt.toIso8601String(),
  };
}
