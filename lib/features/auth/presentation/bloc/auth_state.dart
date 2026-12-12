part of 'auth_bloc.dart';

final class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.pendingChangesBeforeSignOut,
    this.signOutError,
    this.deletingAccount = false,
    this.deleteAccountError,
  });

  final AuthStatus status;
  final AuthUser? user;

  /// Set when sign-out needs confirmation because this many local changes
  /// have not been synced and would be deleted.
  final int? pendingChangesBeforeSignOut;

  /// Set when sign-out failed.
  final AuthErrorType? signOutError;

  final bool deletingAccount;

  /// Set when account deletion failed; nothing was deleted locally.
  final AuthErrorType? deleteAccountError;

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool clearUser = false,
    int? pendingChangesBeforeSignOut,
    bool clearPending = false,
    AuthErrorType? signOutError,
    bool deletingAccount = false,
    AuthErrorType? deleteAccountError,
  }) => AuthState(
    status: status ?? this.status,
    user: clearUser ? null : (user ?? this.user),
    pendingChangesBeforeSignOut: clearPending
        ? null
        : (pendingChangesBeforeSignOut ?? this.pendingChangesBeforeSignOut),
    signOutError: signOutError,
    deletingAccount: deletingAccount,
    deleteAccountError: deleteAccountError,
  );

  @override
  List<Object?> get props => [
    status,
    user,
    pendingChangesBeforeSignOut,
    signOutError,
    deletingAccount,
    deleteAccountError,
  ];
}
