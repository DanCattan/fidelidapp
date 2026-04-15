// test/domain/entities/commerce_progress_test.dart
import 'package:fidelidapp/domain/entities/commerce_progress.dart';
import 'package:fidelidapp/domain/entities/commerce_tier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CommerceProgress.calculateTierForExp', () {
    test('should return bronze for 0 EXP', () {
      expect(CommerceProgress.calculateTierForExp(0), CommerceTier.bronze);
    });

    test('should return bronze for 49 EXP', () {
      expect(CommerceProgress.calculateTierForExp(49), CommerceTier.bronze);
    });

    test('should return silver for 50 EXP', () {
      expect(CommerceProgress.calculateTierForExp(50), CommerceTier.silver);
    });

    test('should return silver for 149 EXP', () {
      expect(CommerceProgress.calculateTierForExp(149), CommerceTier.silver);
    });

    test('should return gold for 150 EXP', () {
      expect(CommerceProgress.calculateTierForExp(150), CommerceTier.gold);
    });

    test('should return gold for 299 EXP', () {
      expect(CommerceProgress.calculateTierForExp(299), CommerceTier.gold);
    });

    test('should return diamond for 300 EXP', () {
      expect(CommerceProgress.calculateTierForExp(300), CommerceTier.diamond);
    });

    test('should return diamond for 1000 EXP', () {
      expect(CommerceProgress.calculateTierForExp(1000), CommerceTier.diamond);
    });
  });

  group('CommerceProgress.addExp', () {
    test('should update EXP and recalculate Tier correctly', () {
      const initial = CommerceProgress(
        clientId: 'client_1',
        commerceId: 'commerce_1',
        totalExp: 40,
        currentTier: CommerceTier.bronze,
      );

      // Add 15 EXP -> Total 55 -> Should be Silver
      final updated = initial.addExp(15);
      
      expect(updated.totalExp, 55);
      expect(updated.currentTier, CommerceTier.silver);
    });

    test('should skip to higher tiers if a lot of EXP is added', () {
      const initial = CommerceProgress(
        clientId: 'client_1',
        commerceId: 'commerce_1',
        totalExp: 0,
        currentTier: CommerceTier.bronze,
      );

      // Add 400 EXP -> Total 400 -> Should be Diamond
      final updated = initial.addExp(400);
      
      expect(updated.totalExp, 400);
      expect(updated.currentTier, CommerceTier.diamond);
    });
  });
}
