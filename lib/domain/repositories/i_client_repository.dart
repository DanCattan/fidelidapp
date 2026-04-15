// lib/domain/repositories/i_client_repository.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/client.dart';
import 'package:fpdart/fpdart.dart';

/// Contract for client profile operations.
abstract interface class IClientRepository {
  /// Fetches the [Client] profile for the given [userId].
  TaskEither<Failure, Client> getClient(String userId);

  /// Streams real-time updates for a client profile.
  Stream<Client> watchClient(String userId);

  /// Creates a client profile after registration.
  TaskEither<Failure, Client> createClient(Client client);
}
