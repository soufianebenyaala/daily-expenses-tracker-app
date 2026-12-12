import 'package:daily_expenses_tracker/app/app.dart';
import 'package:daily_expenses_tracker/app/startup_error_app.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:daily_expenses_tracker/core/di/injection.dart';
import 'package:daily_expenses_tracker/core/errors/app_logger.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:daily_expenses_tracker/features/sync/data/sync_coordinator.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Startup sequence (T11):
/// 1. install global error handlers,
/// 2. read and validate configuration,
/// 3. initialize Supabase and register dependencies,
/// 4. run the app, or a startup error screen if any step fails.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  _installErrorHandlers();

  final AppConfig config;
  try {
    config = AppConfig.fromEnvironment();
  } on ConfigurationException catch (e) {
    AppLogger.error('Invalid configuration', e);
    runApp(
      StartupErrorApp(
        kind: StartupErrorKind.configuration,
        details: e.problems,
      ),
    );
    return;
  }

  try {
    await configureDependencies(config);
  } on Object catch (e, s) {
    AppLogger.error('Startup failed', e, s);
    runApp(const StartupErrorApp(kind: StartupErrorKind.unexpected));
    return;
  }

  // Restore the saved session and start listening for auth changes.
  getIt<AuthBloc>().add(const AuthStarted());
  // Background sync follows the auth state and connectivity (T57).
  getIt<SyncCoordinator>().start();
  runApp(const ExpensesApp());
}

void _installErrorHandlers() {
  FlutterError.onError = (details) {
    AppLogger.error(
      'Flutter framework error',
      details.exception,
      details.stack,
    );
    if (kDebugMode) FlutterError.presentError(details);
  };

  // Uncaught asynchronous errors.
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.error('Uncaught error', error, stack);
    return true;
  };

  // In release builds, replace the red error box with a neutral widget.
  if (kReleaseMode) {
    ErrorWidget.builder = (_) => const Material(
      child: Center(child: Icon(Icons.error_outline, size: 32)),
    );
  }
}
