import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/app/app.dart';
import 'package:clean_code_core_example/config/config.dart';
import 'package:clean_code_core_example/core/core.dart';

Future<void> bootstrap({String? environment}) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Configure enterprise BLoC observer for debug logging
  Bloc.observer = const EnterpriseBlocObserver(
    logEvents: true,
    logTransitions: false,
    logChange: false,
  );

  // Initialize Clean Code Core logger
  FlutterLogger.isEnabled = true;
  logInfo('Initializing Clean Code Core Example Bootstrap', tag: 'BOOTSTRAP');

  // Configure Dependency Injection container
  await configureDependencies(environment: environment);
  logInfo(
    'Dependencies successfully initialized for env: $environment',
    tag: 'BOOTSTRAP',
  );

  if (getIt<AppEnv>().isDev) DevtoolsLogger.instance.hookFlutterLogger();

  runApp(const MyApp());

  // Consent needs the network, so it must not hold back the first frame.
  unawaited(_initAds());
}

Future<void> _initAds() async {
  try {
    await MyAdsService.initFromMain();
  } catch (error, stackTrace) {
    logError(
      'Ads initialization failed',
      error: error,
      stackTrace: stackTrace,
      tag: 'BOOTSTRAP',
    );
  }
}
