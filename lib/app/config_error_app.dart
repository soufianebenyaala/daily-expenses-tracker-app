import 'package:material_ui/material_ui.dart';

/// Shown instead of the app when build-time configuration is missing or
/// unsafe, so a misconfigured build fails clearly rather than at first use.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({required this.problems, super.key});

  final List<String> problems;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(Icons.settings_suggest_outlined, size: 48),
              const SizedBox(height: 16),
              const Text(
                'App configuration error',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              for (final p in problems)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('• $p'),
                ),
              const SizedBox(height: 12),
              const Text(
                'Run the app with --dart-define-from-file=env/dev.json. '
                'See env/README.md.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
