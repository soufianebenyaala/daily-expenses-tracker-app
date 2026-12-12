import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Deep link that Supabase emails (confirmation, password reset) redirect
/// to. Must be listed in Supabase → Authentication → URL Configuration and
/// match the Android intent filter and iOS URL type.
const authRedirectUrl = 'com.soufianebenyaala.dailyexpenses://auth-callback';

/// Initializes Supabase once (T21). The session is persisted on the device
/// and restored on the next launch by `supabase_flutter`.
///
/// Only the project URL and publishable key are used; nothing is logged.
Future<SupabaseClient> initializeSupabase(AppConfig config) async {
  final supabase = await Supabase.initialize(
    url: config.supabaseUrl,
    publishableKey: config.supabasePublishableKey,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
    // Never log requests: they can contain tokens.
    debug: false,
  );
  return supabase.client;
}
