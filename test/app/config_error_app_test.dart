import 'package:daily_expenses_tracker/app/config_error_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lists configuration problems', (tester) async {
    await tester.pumpWidget(
      const ConfigErrorApp(problems: ['SUPABASE_URL is missing.']),
    );
    expect(find.text('App configuration error'), findsOneWidget);
    expect(find.text('• SUPABASE_URL is missing.'), findsOneWidget);
  });
}
