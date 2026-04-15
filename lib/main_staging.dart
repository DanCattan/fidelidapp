// lib/main_staging.dart
// Entry point for the STAGING flavor.
// Uses staging Firebase project with App Check debug token.
import 'package:fidelidapp/core/env/app_environment.dart';
import 'package:fidelidapp/main_common.dart';

/// STAGING flavor entry point.
/// Run with: flutter run -t lib/main_staging.dart --flavor staging
void main() => mainCommon(AppEnvironment.staging);
