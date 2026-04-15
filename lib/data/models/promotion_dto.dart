// lib/data/models/promotion_dto.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/domain/entities/promotion.dart';
import 'package:json_annotation/json_annotation.dart';

part 'promotion_dto.g.dart';

@JsonSerializable()
class PromotionDto {

  const PromotionDto({
    required this.id,
    required this.commerceId,
    required this.title,
    required this.body,
    this.imageUrl,
    required this.type,
    required this.isActive,
    required this.createdAt,
    this.expiresAt,
  });

  factory PromotionDto.fromJson(Map<String, dynamic> json) =>
      _$PromotionDtoFromJson(json);

  factory PromotionDto.fromEntity(Promotion p) {
    return PromotionDto(
      id: p.id,
      commerceId: p.commerceId,
      title: p.title,
      body: p.body,
      imageUrl: p.imageUrl,
      type: p.type.name,
      isActive: p.isActive,
      createdAt: p.createdAt,
      expiresAt: p.expiresAt,
    );
  }
  final String id;
  @JsonKey(name: 'commerce_id')
  final String commerceId;
  final String title;
  final String body;
  @JsonKey(name: 'image_url')
  final String? imageUrl;
  final String type;
  @JsonKey(name: 'is_active')
  final bool isActive;
  @JsonKey(name: 'created_at')
  final dynamic createdAt;
  @JsonKey(name: 'expires_at')
  final dynamic expiresAt;

  Map<String, dynamic> toJson() => _$PromotionDtoToJson(this);

  Promotion toEntity() {
    return Promotion(
      id: id,
      commerceId: commerceId,
      title: title,
      body: body,
      imageUrl: imageUrl,
      type: PromotionTypeExtension.fromString(type),
      isActive: isActive,
      createdAt: _parseDate(createdAt),
      expiresAt: expiresAt != null ? _parseDate(expiresAt) : null,
    );
  }

  DateTime _parseDate(dynamic date) {
    if (date is Timestamp) return date.toDate();
    if (date is String) return DateTime.parse(date);
    return DateTime.now();
  }
}
