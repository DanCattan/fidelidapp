// lib/presentation/viewmodels/client/client_gifts_notifier.dart
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';
import 'package:fidelidapp/domain/repositories/i_gift_repository.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'client_gifts_notifier.g.dart';

@riverpod
class ClientGiftsSnapshot extends _$ClientGiftsSnapshot {
  @override
  Stream<List<ReceivedGift>> build() {
    final user = ref.watch(authProvider).value;
    if (user == null) return Stream.value([]);

    return ref.watch(giftRepositoryProvider).watchClientGifts(user.id);
  }

  Future<void> deleteGift(String giftId) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    await ref.read(giftRepositoryProvider).deleteGift(user.id, giftId);
  }
}

@riverpod
IGiftRepository giftRepository(Ref ref) {
  return getIt<IGiftRepository>();
}

@riverpod
List<ReceivedGift> activeClientGifts(Ref ref) {
  final gifts = ref.watch(clientGiftsSnapshotProvider).value ?? [];
  // Filter out expired if needed, but let's keep them for now and show "Expired" in UI
  return gifts;
}

@riverpod
List<ReceivedGift> giftsForCommerce(Ref ref, String commerceId) {
  final allGifts = ref.watch(activeClientGiftsProvider);
  return allGifts.where((g) => g.commerceId == commerceId).toList();
}
