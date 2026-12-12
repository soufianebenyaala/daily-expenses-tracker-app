import 'package:daily_expenses_tracker/core/widgets/coming_soon.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholder until its feature task is implemented.
class SignUpPage extends StatelessWidget {
  const SignUpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).signUp)),
      body: const ComingSoon(icon: Icons.person_add_outlined),
    );
  }
}
