// test/domain/entities/client_tier_test.dart
import 'package:fidelidapp/domain/entities/client_tier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientTier.fromPoints', () {
    test('should return bronze for 0 points', () {
      expect(ClientTier.fromPoints(0), ClientTier.bronze);
    });

    test('should return bronze for 99 points', () {
      expect(ClientTier.fromPoints(99), ClientTier.bronze);
    });

    test('should return silver for 100 points', () {
      expect(ClientTier.fromPoints(100), ClientTier.silver);
    });

    test('should return gold for 300 points', () {
      expect(ClientTier.fromPoints(300), ClientTier.gold);
    });

    test('should return platinum for 1500 points', () {
      expect(ClientTier.fromPoints(1500), ClientTier.platinum);
    });

    test('should return diamond for 6000 points', () {
      expect(ClientTier.fromPoints(6000), ClientTier.diamond);
    });

    test('should return legend for 12000 points', () {
      expect(ClientTier.fromPoints(12000), ClientTier.legend);
    });
  });

  group('ClientTier.fromString', () {
    test('should parse new standardized strings correctly', () {
      expect(ClientTier.fromString('bronze'), ClientTier.bronze);
      expect(ClientTier.fromString('silver'), ClientTier.silver);
      expect(ClientTier.fromString('gold'), ClientTier.gold);
      expect(ClientTier.fromString('platinum'), ClientTier.platinum);
      expect(ClientTier.fromString('diamond'), ClientTier.diamond);
      expect(ClientTier.fromString('legend'), ClientTier.legend);
    });

    test('should handle legacy strings', () {
      expect(ClientTier.fromString('novato'), ClientTier.bronze);
      expect(ClientTier.fromString('explorador'), ClientTier.silver);
      expect(ClientTier.fromString('oro'), ClientTier.gold);
      expect(ClientTier.fromString('platino'), ClientTier.platinum);
      expect(ClientTier.fromString('diamante'), ClientTier.diamond);
      expect(ClientTier.fromString('leyenda'), ClientTier.legend);
    });

    test('should default to bronze for unknown strings', () {
      expect(ClientTier.fromString('unknown'), ClientTier.bronze);
    });
  });
}
