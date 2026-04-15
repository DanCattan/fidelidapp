// test/unit/domain/use_cases/client/get_available_rewards_use_case_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Unit tests for [GetAvailableRewardsUseCase].
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/entities/reward.dart';
import 'package:fidelidapp/domain/repositories/i_loyalty_program_repository.dart';
import 'package:fidelidapp/domain/use_cases/client/get_available_rewards_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockLoyaltyProgramRepository extends Mock
    implements ILoyaltyProgramRepository {}

void main() {
  late GetAvailableRewardsUseCase useCase;
  late MockLoyaltyProgramRepository mockRepo;

  const commerceId = 'commerce-123';
  const params = GetAvailableRewardsParams(commerceId: commerceId);

  const activeReward = Reward(
    id: 'reward-1',
    programId: 'prog-1',
    name: 'Free Coffee',
    description: 'One free coffee',
    pointsCost: 100,
    stock: 10,
    isActive: true,
  );

  const inactiveReward = Reward(
    id: 'reward-2',
    programId: 'prog-1',
    name: 'Inactive Reward',
    description: 'No longer available',
    pointsCost: 200,
    stock: 5,
    isActive: false,
  );

  const outOfStockReward = Reward(
    id: 'reward-3',
    programId: 'prog-1',
    name: 'Out of stock',
    description: 'No stock',
    pointsCost: 50,
    stock: 0,
    isActive: true,
  );

  final activeProgram = LoyaltyProgram(
    id: 'prog-1',
    commerceId: commerceId,
    name: 'Coffee Club',
    description: 'Earn points with every coffee',
    pointsPerUnit: 1,
    rewards: [activeReward, inactiveReward, outOfStockReward],
    isActive: true,
    createdAt: DateTime(2024, 1, 1),
  );

  setUp(() {
    mockRepo = MockLoyaltyProgramRepository();
    useCase = GetAvailableRewardsUseCase(mockRepo);
  });

  group('GetAvailableRewardsUseCase', () {
    test('returns only active in-stock rewards', () async {
      when(
        () => mockRepo.getProgramsByCommerce(commerceId),
      ).thenReturn(TaskEither.right([activeProgram]));

      final result = await useCase(params).run();

      result.fold((f) => fail('Expected Right, got $f'), (rewards) {
        expect(rewards.length, equals(1));
        expect(rewards.first.id, equals('reward-1'));
      });
    });

    test('returns empty list when no active programs exist', () async {
      when(
        () => mockRepo.getProgramsByCommerce(commerceId),
      ).thenReturn(TaskEither.right([]));

      final result = await useCase(params).run();

      result.fold(
        (f) => fail('Expected Right, got $f'),
        (rewards) => expect(rewards, isEmpty),
      );
    });

    test('returns Left(Failure) on repository error', () async {
      const failure = ServerFailure('Firestore error');
      when(
        () => mockRepo.getProgramsByCommerce(commerceId),
      ).thenReturn(TaskEither.left(failure));

      final result = await useCase(params).run();

      expect(result.isLeft(), isTrue);
    });
  });
}
