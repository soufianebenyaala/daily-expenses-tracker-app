import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget. Routing, theme and localization arrive in T13-T15; until then
/// it shows a placeholder home page.
class ExpensesApp extends StatelessWidget {
  const ExpensesApp({required this.config, super.key});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daily Expenses',
      debugShowCheckedModeBanner: !config.isProduction,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const Scaffold(
        body: Center(child: Text('Daily Expenses')),
      ),
    );
  }
}
