// test/unit/domain/use_cases/auth/get_current_user_use_case_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Unit tests for [GetCurrentUserUseCase].
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/entities/user_role.dart';
import 'package:fidelidapp/domain/repositories/i_auth_repository.dart';
import 'package:fidelidapp/domain/use_cases/auth/get_current_user_use_case.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements IAuthRepository {}

void main() {
  late GetCurrentUserUseCase useCase;
  late MockAuthRepository mockRepo;

  final testUser = AppUser(
    id: 'uid-abc',
    email: 'owner@commerce.com',
    displayName: 'Commerce Owner',
    role: UserRole.commerce,
    createdAt: DateTime(2024, 1, 1),
    hasCompletedOnboarding: true,
  );

  setUp(() {
    mockRepo = MockAuthRepository();
    useCase = GetCurrentUserUseCase(mockRepo);
  });

  group('GetCurrentUserUseCase', () {
    test('returns Right(AppUser) when a session is active', () async {
      when(
        () => mockRepo.getCurrentUser(),
      ).thenReturn(TaskEither.right(testUser));

      final result = await useCase(const NoParams()).run();

      expect(result, equals(right(testUser)));
      verify(() => mockRepo.getCurrentUser()).called(1);
    });

    test('returns Left(AuthFailure) when no session is active', () async {
      const failure = AuthFailure('No hay sesión activa.');
      when(
        () => mockRepo.getCurrentUser(),
      ).thenReturn(TaskEither.left(failure));

      final result = await useCase(const NoParams()).run();

      expect(result, equals(left(failure)));
    });
  });
}
