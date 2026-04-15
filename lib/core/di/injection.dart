// lib/core/di/injection.dart
// ─────────────────────────────────────────────────────────────────────────────
// Dependency Injection setup using get_it + injectable.
//
// WHY get_it over Riverpod providers for services:
//  - Services (DataSources, Repositories) are stateless singletons.
//    Riverpod is reserved for reactive UI state (ViewModels).
//  - get_it provides sync access during DI setup without BuildContext.
//  - injectable generates the boilerplate via `@injectable` / `@singleton`.
//
// After running `build_runner`, this file imports the generated
// `injection.config.dart` which registers all annotated classes.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/di/injection.config.dart';
import 'package:fidelidapp/core/env/app_environment.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

/// The global service locator.
final GetIt getIt = GetIt.instance;

/// Registers all annotated services, repositories and use cases.
///
/// [environment] selects which registered instances to use
/// (e.g. real vs. mock data sources per environment).
@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
)
Future<void> configureDependencies(AppEnvironment environment) async =>
    getIt.init(environment: environment.name);
