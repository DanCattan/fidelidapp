// test/domain/entities/client_tier_test.dart
import 'package:fidelidapp/domain/entities/client_tier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientTier.fromPoints', () {
    test('should return novato for 0 points', () {
      expect(ClientTier.fromPoints(0), ClientTier.novato);
    });

    test('should return novato for 99 points', () {
      expect(ClientTier.fromPoints(99), ClientTier.novato);
    });

    test('should return explorador for 100 points', () {
      expect(ClientTier.fromPoints(100), ClientTier.explorador);
    });

    test('should return oro for 300 points', () {
      expect(ClientTier.fromPoints(300), ClientTier.oro);
    });

    test('should return platino for 1500 points', () {
      expect(ClientTier.fromPoints(1500), ClientTier.platino);
    });

    test('should return diamante for 6000 points', () {
      expect(ClientTier.fromPoints(6000), ClientTier.diamante);
    });

    test('should return leyenda for 12000 points', () {
      expect(ClientTier.fromPoints(12000), ClientTier.leyenda);
    });
  });

  group('ClientTier.fromString', () {
    test('should parse valid strings correctly', () {
      expect(ClientTier.fromString('novato'), ClientTier.novato);
      expect(ClientTier.fromString('explorador'), ClientTier.explorador);
      expect(ClientTier.fromString('oro'), ClientTier.oro);
      expect(ClientTier.fromString('platino'), ClientTier.platino);
      expect(ClientTier.fromString('diamante'), ClientTier.diamante);
      expect(ClientTier.fromString('leyenda'), ClientTier.leyenda);
    });

    test('should handle legacy strings', () {
      expect(ClientTier.fromString('bronze'), ClientTier.explorador);
      expect(ClientTier.fromString('silver'), ClientTier.oro);
      expect(ClientTier.fromString('gold'), ClientTier.oro);
      expect(ClientTier.fromString('platinum'), ClientTier.platino);
    });

    test('should default to novato for unknown strings', () {
      expect(ClientTier.fromString('unknown'), ClientTier.novato);
    });
  });
}
