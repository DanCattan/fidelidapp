// lib/domain/entities/promotion.dart

import 'package:equatable/equatable.dart';

enum PromotionType {
  broadcast, // Push immediate
  proximity, // Geo-trigger
}

extension PromotionTypeExtension on PromotionType {
  static PromotionType fromString(String value) {
    return PromotionType.values.firstWhere(
      (e) => e.name == value.toLowerCase(),
      orElse: () => PromotionType.broadcast,
    );
  }
}

class Promotion extends Equatable {

  const Promotion({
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
  final String id;
  final String commerceId;
  final String title;
  final String body;
  final String? imageUrl;
  final PromotionType type;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? expiresAt;

  @override
  List<Object?> get props => [
        id,
        commerceId,
        title,
        body,
        imageUrl,
        type,
        isActive,
        createdAt,
        expiresAt,
      ];

  Promotion copyWith({
    String? id,
    String? commerceId,
    String? title,
    String? body,
    String? imageUrl,
    PromotionType? type,
    bool? isActive,
    DateTime? createdAt,
    DateTime? expiresAt,
  }) {
    return Promotion(
      id: id ?? this.id,
      commerceId: commerceId ?? this.commerceId,
      title: title ?? this.title,
      body: body ?? this.body,
      imageUrl: imageUrl ?? this.imageUrl,
      type: type ?? this.type,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
}
