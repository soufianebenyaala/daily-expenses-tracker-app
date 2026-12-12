part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Restore the saved session and start listening for changes.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class _AuthChanged extends AuthEvent {
  const _AuthChanged(this.change);

  final AuthChange change;

  @override
  List<Object?> get props => [change];
}

/// Sign out. Without [confirmed], asks first when unsynced changes exist.
final class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested({this.confirmed = false});

  final bool confirmed;

  @override
  List<Object?> get props => [confirmed];
}

/// Permanently delete the account (already confirmed in the UI).
final class AuthDeleteAccountRequested extends AuthEvent {
  const AuthDeleteAccountRequested();
}

/// The user dismissed the unsynced-changes warning.
final class AuthSignOutCancelled extends AuthEvent {
  const AuthSignOutCancelled();
}

/// The new password was saved; leave the password-recovery state.
final class AuthPasswordRecoveryCompleted extends AuthEvent {
  const AuthPasswordRecoveryCompleted();
}
