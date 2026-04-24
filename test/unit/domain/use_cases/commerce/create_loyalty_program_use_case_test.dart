// test/unit/domain/use_cases/commerce/create_loyalty_program_use_case_test.dart
// Tests for the subscription-guarded [CreateLoyaltyProgramUseCase].
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/entities/subscription_status.dart';
import 'package:fidelidapp/domain/entities/subscription_tier.dart';
import 'package:fidelidapp/domain/repositories/i_commerce_repository.dart';
import 'package:fidelidapp/domain/repositories/i_loyalty_program_repository.dart';
import 'package:fidelidapp/domain/use_cases/commerce/create_loyalty_program_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockCommerceRepo extends Mock implements ICommerceRepository {}

class MockProgramRepo extends Mock implements ILoyaltyProgramRepository {}

class LoyaltyProgramFake extends Fake implements LoyaltyProgram {}

void main() {
  late CreateLoyaltyProgramUseCase useCase;
  late MockCommerceRepo mockCommerceRepo;
  late MockProgramRepo mockProgramRepo;

  final activeCommerce = Commerce(
    id: 'c-001',
    ownerId: 'owner-uid',
    name: 'Test Commerce',
    category: 'Food',
    subscriptionStatus: SubscriptionStatus.active,
    subscriptionTier: SubscriptionTier.pro,
    subscriptionExpiry: DateTime.now().toUtc().add(const Duration(days: 30)),
    createdAt: DateTime(2024, 1, 1),
  );

  final expiredCommerce = Commerce(
    id: 'c-002',
    ownerId: 'owner-uid',
    name: 'Expired Commerce',
    category: 'Retail',
    subscriptionStatus: SubscriptionStatus.expired,
    subscriptionTier: SubscriptionTier.lite,
    subscriptionExpiry: DateTime.now().toUtc().subtract(
      const Duration(days: 1),
    ),
    createdAt: DateTime(2024, 1, 1),
  );

  final testProgram = LoyaltyProgram(
    id: 'prg-001',
    commerceId: 'c-001',
    name: 'Coffee Club',
    description: '1 punto por cada \$1 gastado',
    pointsPerUnit: 1,
    rewards: const [],
    isActive: true,
    createdAt: DateTime(2024, 6, 1),
  );

  setUpAll(() {
    registerFallbackValue(LoyaltyProgramFake());
  });

  setUp(() {
    mockCommerceRepo = MockCommerceRepo();
    mockProgramRepo = MockProgramRepo();
    useCase = CreateLoyaltyProgramUseCase(mockProgramRepo, mockCommerceRepo);
  });

  group('CreateLoyaltyProgramUseCase', () {
    test('creates program when commerce has active subscription', () async {
      when(
        () => mockCommerceRepo.getCommerce('c-001'),
      ).thenReturn(TaskEither.right(activeCommerce));
      when(
        () => mockProgramRepo.createProgram(testProgram),
      ).thenReturn(TaskEither.right(testProgram));

      final result = await useCase(
        CreateProgramParams(program: testProgram, commerceId: 'c-001'),
      ).run();

      expect(result, equals(right(testProgram)));
      verify(() => mockProgramRepo.createProgram(testProgram)).called(1);
    });

    test(
      'returns SubscriptionExpiredFailure when subscription has expired',
      () async {
        when(
          () => mockCommerceRepo.getCommerce('c-002'),
        ).thenReturn(TaskEither.right(expiredCommerce));

        final result = await useCase(
          CreateProgramParams(program: testProgram, commerceId: 'c-002'),
        ).run();

        expect(result.isLeft(), isTrue);
        result.fold(
          (f) => expect(f, isA<SubscriptionExpiredFailure>()),
          (_) => fail('Expected Left'),
        );
        // Program repo should NOT be called when subscription is invalid.
        verifyNever(() => mockProgramRepo.createProgram(any()));
      },
    );
  });
}
