import 'package:fidelidapp/core/env/app_environment.dart';
import 'package:fidelidapp/main_common.dart';

/// DEV flavor entry point.
/// Run with: flutter run -t lib/main_dev.dart --flavor dev
void main() async {
  await mainCommon(AppEnvironment.dev);
}
