import 'package:flutter/foundation.dart';

/// Coarse sign-in state used by the router for redirects.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Listenable source of [AuthStatus]. The router refreshes whenever it
/// changes. Until the AuthBloc exists (T23) the status stays
/// [AuthStatus.unauthenticated]; the AuthBloc will drive it from Supabase.
class AuthStatusNotifier extends ValueNotifier<AuthStatus> {
  AuthStatusNotifier([super.value = AuthStatus.unknown]);
}
