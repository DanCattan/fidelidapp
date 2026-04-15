// lib/main_prod.dart
// Entry point for the PRODUCTION flavor.
// App Check enforced. No debug tokens. No emulators.
import 'package:fidelidapp/core/env/app_environment.dart';
import 'package:fidelidapp/main_common.dart';

/// PROD flavor entry point.
/// Run with: flutter run -t lib/main_prod.dart --flavor prod
void main() => mainCommon(AppEnvironment.prod);
