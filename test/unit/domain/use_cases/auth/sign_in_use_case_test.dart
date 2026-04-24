// test/unit/domain/use_cases/auth/sign_in_use_case_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Unit tests for [SignInUseCase].
//
// Tests verify:
//  1. Successful sign-in: returns Right(AppUser)
//  2. Wrong credentials: returns Left(AuthFailure)
//  3. Network failure: returns Left(NetworkFailure)
//
// All tests use Mocktail to mock [IAuthRepository] — no real Firebase calls.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/entities/user_role.dart';
import 'package:fidelidapp/domain/repositories/i_auth_repository.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_in_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

// ── Mocks ─────────────────────────────────────────────────────────────────
class MockAuthRepository extends Mock implements IAuthRepository {}

void main() {
  late SignInUseCase useCase;
  late MockAuthRepository mockRepo;

  // ── Fixtures ──────────────────────────────────────────────────────────────
  const testParams = SignInParams(
    email: 'test@fidelidapp.com',
    password: 'Test1234!',
  );

  final testUser = AppUser(
    id: 'uid-123',
    email: 'test@fidelidapp.com',
    displayName: 'Test User',
    role: UserRole.client,
    createdAt: DateTime(2024, 1, 1),
    hasCompletedOnboarding: true,
  );

  setUp(() {
    mockRepo = MockAuthRepository();
    useCase = SignInUseCase(mockRepo);
  });

  group('SignInUseCase', () {
    test('should return Right(AppUser) when credentials are valid', () async {
      // Arrange
      when(
        () => mockRepo.signInWithEmail(
          email: testParams.email,
          password: testParams.password,
        ),
      ).thenReturn(TaskEither.right(testUser));

      // Act
      final result = await useCase(testParams).run();

      // Assert
      expect(result, equals(right(testUser)));
      verify(
        () => mockRepo.signInWithEmail(
          email: testParams.email,
          password: testParams.password,
        ),
      ).called(1);
    });

    test('should return Left(AuthFailure) on wrong credentials', () async {
      // Arrange
      const failure = AuthFailure('Email o contraseña incorrectos.');
      when(
        () => mockRepo.signInWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenReturn(TaskEither.left(failure));

      // Act
      final result = await useCase(testParams).run();

      // Assert
      expect(result, equals(left(failure)));
    });

    test('should return Left(NetworkFailure) on no internet', () async {
      // Arrange
      const failure = NetworkFailure();
      when(
        () => mockRepo.signInWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenReturn(TaskEither.left(failure));

      // Act
      final result = await useCase(testParams).run();

      // Assert
      expect(result.isLeft(), isTrue);
      result.fold(
        (f) => expect(f, isA<NetworkFailure>()),
        (_) => fail('Expected Left'),
      );
    });
  });
}
