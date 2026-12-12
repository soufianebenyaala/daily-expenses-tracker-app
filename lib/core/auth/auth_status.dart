import 'package:flutter/foundation.dart';

/// Coarse sign-in state used by the router for redirects.
enum AuthStatus {
  unknown,
  authenticated,
  unauthenticated,

  /// Opened a password-reset link; must set a new password first.
  passwordRecovery,
}

/// Listenable source of [AuthStatus]. The router refreshes whenever it
/// changes. The AuthBloc keeps it in sync with the Supabase session.
class AuthStatusNotifier extends ValueNotifier<AuthStatus> {
  AuthStatusNotifier([super.value = AuthStatus.unknown]);
}
