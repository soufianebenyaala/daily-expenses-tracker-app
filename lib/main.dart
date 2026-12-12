import 'package:daily_expenses_tracker/app/app.dart';
import 'package:daily_expenses_tracker/app/config_error_app.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:material_ui/material_ui.dart';

/// Bootstrap only: read configuration, then start the app.
///
/// Supabase, dependency injection and the database are initialised here in
/// later tasks (T12, T21).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final AppConfig config;
  try {
    config = AppConfig.fromEnvironment();
  } on ConfigurationException catch (e) {
    runApp(ConfigErrorApp(problems: e.problems));
    return;
  }
  runApp(ExpensesApp(config: config));
}
