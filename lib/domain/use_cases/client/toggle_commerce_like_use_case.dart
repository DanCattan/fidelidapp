import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/commerce_progress.dart';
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


  @override
  TaskEither<Failure, Unit> call(ToggleLikeParams params) =>
      TaskEither<Failure, CommerceProgress>(() => _progressRepository.getProgress(
        clientId: params.clientId,
        commerceId: params.commerceId,
      )).flatMap((progress) {
        final hasLiked = progress.hasLiked;
        final newProgress = progress.copyWith(hasLiked: !hasLiked);

        return TaskEither<Failure, void>(
          () => _progressRepository.updateProgress(newProgress),
        ).flatMap((_) => _commerceRepository.toggleLike(
              params.commerceId,
              increment: !hasLiked,
            ));
      });
}
