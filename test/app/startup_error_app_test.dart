import 'package:daily_expenses_tracker/app/startup_error_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lists configuration problems', (tester) async {
    await tester.pumpWidget(
      const StartupErrorApp(
        kind: StartupErrorKind.configuration,
        details: ['SUPABASE_URL is missing.'],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('App configuration error'), findsOneWidget);
    expect(find.text('• SUPABASE_URL is missing.'), findsOneWidget);
  });

  testWidgets('shows a generic message for unexpected errors', (tester) async {
    await tester.pumpWidget(
      const StartupErrorApp(kind: StartupErrorKind.unexpected),
    );
    await tester.pumpAndSettle();
    expect(find.text('The app could not start'), findsOneWidget);
  });
}
