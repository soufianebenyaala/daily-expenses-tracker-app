part of 'auth_bloc.dart';

final class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.pendingChangesBeforeSignOut,
    this.signOutError,
  });

  final AuthStatus status;
  final AuthUser? user;

  /// Set when sign-out needs confirmation because this many local changes
  /// have not been synced and would be deleted.
  final int? pendingChangesBeforeSignOut;

  /// Set when sign-out failed.
  final AuthErrorType? signOutError;

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool clearUser = false,
    int? pendingChangesBeforeSignOut,
    bool clearPending = false,
    AuthErrorType? signOutError,
  }) => AuthState(
    status: status ?? this.status,
    user: clearUser ? null : (user ?? this.user),
    pendingChangesBeforeSignOut: clearPending
        ? null
        : (pendingChangesBeforeSignOut ?? this.pendingChangesBeforeSignOut),
    signOutError: signOutError,
  );

  @override
  List<Object?> get props => [
    status,
    user,
    pendingChangesBeforeSignOut,
    signOutError,
  ];
}
