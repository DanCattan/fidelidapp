// lib/domain/use_cases/use_case.dart
// ─────────────────────────────────────────────────────────────────────────────
// Base interface for all Use Cases.
//
// WHY a base interface:
//  - Enforces a single `call()` method contract across all use cases.
//  - Makes use cases trivially mockable in tests.
//  - Pairs with fpdart's TaskEither for async, composable error handling.
//
// TaskEither<L, R> is a lazy async computation that produces Either<L, R>.
// Using `TaskEither` instead of `Future<Either>` allows composing use cases
// with `.flatMap`, `.map`, etc., without nested awaits.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fpdart/fpdart.dart';

/// A use case with [Params] that returns [TaskEither<Failure, Result>].
///
/// Generic params:
///  - [Result]: the success type
///  - [Params]: the input params object (use [NoParams] for param-free cases)
abstract interface class UseCase<Result, Params> {
  /// Executes the use case with the given [params].
  TaskEither<Failure, Result> call(Params params);
}

/// A use case with no input parameters.
abstract interface class NoParamsUseCase<Result> {
  /// Executes the use case.
  TaskEither<Failure, Result> call();
}

/// Used as [Params] type for use cases that require no input.
final class NoParams {
  /// Singleton.
  const NoParams();
}
