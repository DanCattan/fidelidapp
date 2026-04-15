// lib/data/models/gamification_settings_dto.dart
// ─────────────────────────────────────────────────────────────────────────────
// DTO for GamificationSettings. Serializes to/from Firestore map.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';

class GamificationSettingsDto {

  factory GamificationSettingsDto.fromJson(Map<String, dynamic> json) =>
      GamificationSettingsDto(
        rewardPerStamp: (json['reward_per_stamp'] as num?)?.toInt() ?? 50,
        rewardPerPrize: (json['reward_per_prize'] as num?)?.toInt() ?? 200,
        tierBenefits: (json['tier_benefits'] as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k, v as String)),
        surpriseGifts: (json['surprise_gifts'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
      );

  factory GamificationSettingsDto.fromEntity(GamificationSettings? settings) =>
      GamificationSettingsDto(
        rewardPerStamp: settings?.rewardPerStamp,
        rewardPerPrize: settings?.rewardPerPrize,
        tierBenefits: settings?.tierBenefits,
        surpriseGifts:
            settings?.surpriseGifts.map((g) => g.toJson()).toList(),
      );
  const GamificationSettingsDto({
    this.rewardPerStamp,
    this.rewardPerPrize,
    this.tierBenefits,
    this.surpriseGifts,
  });

  final int? rewardPerStamp;
  final int? rewardPerPrize;
  final Map<String, String>? tierBenefits;
  final List<Map<String, dynamic>>? surpriseGifts;

  Map<String, dynamic> toJson() => {
    'reward_per_stamp': rewardPerStamp ?? 50,
    'reward_per_prize': rewardPerPrize ?? 200,
    if (tierBenefits != null) 'tier_benefits': tierBenefits,
    if (surpriseGifts != null) 'surprise_gifts': surpriseGifts,
  };

  GamificationSettings toEntity({String? docId}) => GamificationSettings(
    rewardPerStamp: rewardPerStamp ?? 50,
    rewardPerPrize: rewardPerPrize ?? 200,
    tierBenefits: tierBenefits ?? const {},
    surpriseGifts: surpriseGifts
        ?.map(SurpriseGift.fromJson)
        .toList() ?? const [],
    programDocumentId: docId,
  );
}
