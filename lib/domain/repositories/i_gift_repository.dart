// lib/domain/repositories/i_gift_repository.dart
import 'package:fidelidapp/domain/entities/surprise_gift.dart';

abstract class IGiftRepository {
  Stream<List<ReceivedGift>> watchClientGifts(String clientId);
  Future<void> deleteGift(String clientId, String giftId);
}
