// lib/domain/entities/surprise_gift.dart
// ─────────────────────────────────────────────────────────────────────────────
// Defines a merchant-configured Surprise Gift with its trigger condition,
// expiry, and display metadata. These gifts do NOT grant EXP or count as
// redemptions — they are a 100% merchant-funded delight mechanism.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:collection/collection.dart';

// ── Gift Reward Type ─────────────────────────────────────────────────────────

/// The type of reward a surprise gift delivers.
enum GiftRewardType {
  /// Automatically adds extra stamps to the client's card.
  bonusStamps,

  /// A physical/service item the client must redeem via QR at the commerce.
  redeemableItem,
}

extension GiftRewardTypeX on GiftRewardType {
  String get label {
    switch (this) {
      case GiftRewardType.bonusStamps:
        return 'Sellos Extra';
      case GiftRewardType.redeemableItem:
        return 'Producto/Servicio';
    }
  }

  String get description {
    switch (this) {
      case GiftRewardType.bonusStamps:
        return 'Se añaden sellos adicionales automáticamente al escanear.';
      case GiftRewardType.redeemableItem:
        return 'El cliente recibe un vale canjeable en tu local.';
    }
  }

  static GiftRewardType fromString(String s) =>
      GiftRewardType.values.firstWhereOrNull((e) => e.name == s) ??
      GiftRewardType.redeemableItem;
}

// ── Surprise Trigger ─────────────────────────────────────────────────────────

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

// ── Surprise Gift (Merchant Configuration Rule) ──────────────────────────────

/// A single merchant-configured Surprise Gift rule.
class SurpriseGift {

  factory SurpriseGift.fromJson(Map<String, dynamic> json) => SurpriseGift(
    id: json['id'] as String,
    name: json['name'] as String,
    trigger: SurpriseTriggerX.fromString(json['trigger'] as String? ?? ''),
    triggerValue: json['trigger_value'] as int?,
    isEnabled: json['is_enabled'] as bool? ?? true,
    isSingleUse: json['is_single_use'] as bool? ?? true,
    activeUntil: json['active_until'] != null
        ? DateTime.tryParse(json['active_until'] as String)
        : null,
    giftValidDays: json['gift_valid_days'] as int? ?? 7,
    rewardType: GiftRewardTypeX.fromString(
        json['reward_type'] as String? ?? 'redeemableItem'),
    bonusStampsAmount: json['bonus_stamps_amount'] as int? ?? 2,
    redeemableItemName: json['redeemable_item_name'] as String?,
  );
  const SurpriseGift({
    required this.id,
    required this.name,
    required this.trigger,
    this.triggerValue,
    this.isEnabled = true,
    this.isSingleUse = true,
    this.activeUntil,
    this.giftValidDays = 7,
    this.rewardType = GiftRewardType.redeemableItem,
    this.bonusStampsAmount = 2,
    this.redeemableItemName,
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

  /// Whether this gift can be received only once per client.
  final bool isSingleUse;

  /// Required only when trigger == [SurpriseTrigger.limitedTime].
  /// The gift rule stops firing after this DateTime.
  final DateTime? activeUntil;

  /// How many days the client has to claim this gift after receiving it.
  /// Defaults to 7 days.
  final int giftValidDays;

  /// The type of reward: bonus stamps (automatic) or redeemable item (QR canje).
  final GiftRewardType rewardType;

  /// Number of extra stamps to award. Only used when [rewardType] == [GiftRewardType.bonusStamps].
  final int bonusStampsAmount;

  /// Name of the redeemable item (e.g. "Café gratis"). Only used when
  /// [rewardType] == [GiftRewardType.redeemableItem].
  final String? redeemableItemName;

  /// Returns true if this gift rule is still within its valid window.
  bool get isCurrentlyActive {
    if (!isEnabled) return false;
    if (trigger == SurpriseTrigger.limitedTime && activeUntil != null) {
      return DateTime.now().isBefore(activeUntil!);
    }
    return true;
  }

  /// Human-readable reward description for UI display.
  String get rewardDescription {
    switch (rewardType) {
      case GiftRewardType.bonusStamps:
        return '$bonusStampsAmount sellos extra';
      case GiftRewardType.redeemableItem:
        return redeemableItemName ?? name;
    }
  }

  SurpriseGift copyWith({
    String? id,
    String? name,
    SurpriseTrigger? trigger,
    int? triggerValue,
    bool? isEnabled,
    bool? isSingleUse,
    DateTime? activeUntil,
    int? giftValidDays,
    GiftRewardType? rewardType,
    int? bonusStampsAmount,
    String? redeemableItemName,
  }) {
    return SurpriseGift(
      id: id ?? this.id,
      name: name ?? this.name,
      trigger: trigger ?? this.trigger,
      triggerValue: triggerValue ?? this.triggerValue,
      isEnabled: isEnabled ?? this.isEnabled,
      isSingleUse: isSingleUse ?? this.isSingleUse,
      activeUntil: activeUntil ?? this.activeUntil,
      giftValidDays: giftValidDays ?? this.giftValidDays,
      rewardType: rewardType ?? this.rewardType,
      bonusStampsAmount: bonusStampsAmount ?? this.bonusStampsAmount,
      redeemableItemName: redeemableItemName ?? this.redeemableItemName,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'trigger': trigger.name,
    if (triggerValue != null) 'trigger_value': triggerValue,
    'is_enabled': isEnabled,
    'is_single_use': isSingleUse,
    if (activeUntil != null) 'active_until': activeUntil!.toIso8601String(),
    'gift_valid_days': giftValidDays,
    'reward_type': rewardType.name,
    'bonus_stamps_amount': bonusStampsAmount,
    if (redeemableItemName != null) 'redeemable_item_name': redeemableItemName,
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
          giftValidDays == other.giftValidDays &&
          rewardType == other.rewardType &&
          bonusStampsAmount == other.bonusStampsAmount &&
          redeemableItemName == other.redeemableItemName;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      trigger.hashCode ^
      triggerValue.hashCode ^
      isEnabled.hashCode ^
      activeUntil.hashCode ^
      giftValidDays.hashCode ^
      rewardType.hashCode ^
      bonusStampsAmount.hashCode ^
      redeemableItemName.hashCode;
}

class ReceivedGiftStatus {
  static const pending = 'pending';
  static const redeemed = 'redeemed';
  static const expired = 'expired';
}

// ── Received Gift (Client-side instance) ─────────────────────────────────────

/// A received gift instance for a specific client.
/// Written to Firestore as a sub-document: clients/{id}/gifts/{giftId}
class ReceivedGift {

  factory ReceivedGift.fromJson(String docId, Map<String, dynamic> json) =>
      ReceivedGift(
        id: docId,
        commerceId: json['commerce_id'] as String,
        commerceName: json['commerce_name'] as String? ?? '',
        commerceLogoUrl: json['commerce_logo_url'] as String?,
        giftName: json['gift_name'] as String,
        receivedAt: DateTime.parse(json['received_at'] as String),
        expiresAt: DateTime.parse(json['expires_at'] as String),
        status: json['status'] as String? ?? 'pending',
        rewardType: GiftRewardTypeX.fromString(
            json['reward_type'] as String? ?? 'redeemableItem'),
        redeemedAt: json['redeemed_at'] != null
            ? DateTime.tryParse(json['redeemed_at'] as String)
            : null,
        bonusStampsAwarded: json['bonus_stamps_awarded'] as int?,
        clientName: json['client_name'] as String?,
        triggerType: json['trigger_type'] as String?,
        giftRuleId: json['gift_rule_id'] as String?,
      );
  const ReceivedGift({
    required this.id,
    required this.commerceId,
    required this.commerceName,
    this.commerceLogoUrl,
    required this.giftName,
    required this.receivedAt,
    required this.expiresAt,
    this.status = 'pending',
    this.rewardType = GiftRewardType.redeemableItem,
    this.redeemedAt,
    this.bonusStampsAwarded,
    this.clientName,
    this.triggerType,
    this.giftRuleId,
  });

  final String id;
  final String commerceId;
  final String commerceName;
  final String? commerceLogoUrl;
  final String giftName;
  final DateTime receivedAt;

  /// When this specific instance expires (receivedAt + giftValidDays).
  final DateTime expiresAt;

  /// Current status: "pending", "redeemed", or "expired".
  final String status;

  /// The type of reward delivered.
  final GiftRewardType rewardType;

  /// When the gift was redeemed (null if still pending).
  final DateTime? redeemedAt;

  /// Number of bonus stamps awarded (only for bonusStamps type).
  final int? bonusStampsAwarded;

  /// Name of the client who received this gift (for commerce metrics).
  final String? clientName;

  /// The trigger that fired this gift (for commerce metrics).
  final String? triggerType;

  /// The ID of the gift rule that generated this instance (for grouping).
  final String? giftRuleId;

  /// Whether this gift has expired (time-based OR already redeemed).
  bool get isExpired => status == 'redeemed' || DateTime.now().isAfter(expiresAt);

  /// Whether this gift can still be redeemed.
  bool get isRedeemable =>
      status == 'pending' &&
      rewardType == GiftRewardType.redeemableItem &&
      DateTime.now().isBefore(expiresAt);

  /// Whether this gift was already redeemed.
  bool get isRedeemed => status == 'redeemed';

  /// Whether this gift expired without being redeemed.
  bool get isExpiredUnredeemed =>
      status == 'pending' && DateTime.now().isAfter(expiresAt);

  Map<String, dynamic> toJson() => {
    'commerce_id': commerceId,
    'commerce_name': commerceName,
    'commerce_logo_url': commerceLogoUrl,
    'gift_name': giftName,
    'received_at': receivedAt.toIso8601String(),
    'expires_at': expiresAt.toIso8601String(),
    'status': status,
    'reward_type': rewardType.name,
    if (redeemedAt != null) 'redeemed_at': redeemedAt!.toIso8601String(),
    if (bonusStampsAwarded != null) 'bonus_stamps_awarded': bonusStampsAwarded,
    if (clientName != null) 'client_name': clientName,
    if (triggerType != null) 'trigger_type': triggerType,
    if (giftRuleId != null) 'gift_rule_id': giftRuleId,
  };
}

// ── Issued Gift Record (Commerce-side mirror for metrics) ────────────────────

/// A mirror record stored in commerces/{id}/issued_gifts/{giftId}
/// for fast commerce-side metrics queries.
class IssuedGiftRecord {

  factory IssuedGiftRecord.fromJson(String docId, Map<String, dynamic> json) =>
      IssuedGiftRecord(
        id: docId,
        clientId: json['client_id'] as String,
        clientName: json['client_name'] as String? ?? 'Cliente',
        giftName: json['gift_name'] as String,
        giftRuleId: json['gift_rule_id'] as String? ?? '',
        triggerType: json['trigger_type'] as String? ?? '',
        rewardType: json['reward_type'] as String? ?? 'redeemableItem',
        status: json['status'] as String? ?? 'pending',
        issuedAt: DateTime.parse(json['issued_at'] as String),
        redeemedAt: json['redeemed_at'] != null
            ? DateTime.tryParse(json['redeemed_at'] as String)
            : null,
      );
  const IssuedGiftRecord({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.giftName,
    required this.giftRuleId,
    required this.triggerType,
    required this.rewardType,
    required this.status,
    required this.issuedAt,
    this.redeemedAt,
  });

  final String id;
  final String clientId;
  final String clientName;
  final String giftName;
  final String giftRuleId;
  final String triggerType;
  final String rewardType; // 'bonusStamps' | 'redeemableItem'
  final String status;     // 'pending' | 'redeemed'
  final DateTime issuedAt;
  final DateTime? redeemedAt;

  bool get isRedeemed => status == 'redeemed';
}
