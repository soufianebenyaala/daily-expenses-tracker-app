import 'package:daily_expenses_tracker/app/app.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('starts with a valid configuration', (tester) async {
    final config = AppConfig.fromValues(
      environment: 'development',
      supabaseUrl: 'https://abc.supabase.co',
      supabasePublishableKey: 'sb_publishable_abc',
    );
    await tester.pumpWidget(ExpensesApp(config: config));
    expect(find.text('Daily Expenses'), findsOneWidget);
  });
}
