import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/domain/repositories/commerce_progress_repository.dart';
import 'package:fidelidapp/domain/repositories/i_commerce_repository.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Parameters for [ToggleCommerceLikeUseCase].
class ToggleLikeParams {
  /// Creates [ToggleLikeParams].
  const ToggleLikeParams({required this.clientId, required this.commerceId});

  /// ID of the client emitting the like.
  final String clientId;

  /// ID of the commerce being liked/unliked.
  final String commerceId;
}

/// Toggles the 'hasLiked' status of a user's [CommerceProgress] and
/// simultaneously increments/decrements the global `likesCount` on [Commerce].
@injectable
class ToggleCommerceLikeUseCase implements UseCase<Unit, ToggleLikeParams> {
  /// Creates [ToggleCommerceLikeUseCase].
  const ToggleCommerceLikeUseCase(
    this._commerceRepository,
    this._progressRepository,
  );

  final ICommerceRepository _commerceRepository;
  final CommerceProgressRepository _progressRepository;

  static const _tag = 'ToggleCommerceLikeUseCase';

  @override
  TaskEither<Failure, Unit> call(
    ToggleLikeParams params,
  ) => TaskEither(() async {
    try {
      final progressEither = await _progressRepository.getProgress(
        clientId: params.clientId,
        commerceId: params.commerceId,
      );

      return progressEither.fold(
        (l) => left(ServerFailure('Error fetching progress: $l')),
        (progress) async {
          final hasLiked = progress.hasLiked;
          final newProgress = progress.copyWith(hasLiked: !hasLiked);

          final commerceEither = await _commerceRepository
              .getCommerce(params.commerceId)
              .run();

          return commerceEither.fold(
            (l) => left(ServerFailure('Error fetching commerce: $l')),
            (commerce) async {
              final currentLikes = commerce.likesCount;
              final updatedCommerce = commerce.copyWith(
                likesCount: hasLiked
                    ? (currentLikes > 0 ? currentLikes - 1 : 0)
                    : currentLikes + 1,
              );

              // Update progress first to ensure fraud prevention
              await _progressRepository.updateProgress(newProgress);
              await _commerceRepository.updateCommerce(updatedCommerce).run();

              AppLogger.i(
                _tag,
                'User ${params.clientId} toggled like for ${params.commerceId}. Now liked: ${!hasLiked}',
              );
              return right(unit);
            },
          );
        },
      );
    } catch (e) {
      AppLogger.e(_tag, 'Unexpected error in ToggleCommerceLikeUseCase', e);
      return left(ServerFailure('Error inesperado: $e'));
    }
  });
}
