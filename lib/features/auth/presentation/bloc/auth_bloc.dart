import 'dart:async';

import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/errors/app_logger.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/user_data_repository.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/delete_account.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/restore_session.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_out.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// Owns the authentication state (T23).
///
/// Keeps [SessionUser] (data scope) and [AuthStatusNotifier] (router
/// redirects) in step with the Supabase session, and provisions per-user
/// defaults on sign-in (T25).
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required AuthRepository authRepository,
    required this._userData,
    required this._sessionUser,
    required this._statusNotifier,
  }) : _auth = authRepository,
       super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<_AuthChanged>(_onChanged);
    on<AuthSignOutRequested>(_onSignOutRequested);
    on<AuthDeleteAccountRequested>(_onDeleteAccount);
    on<AuthPasswordRecoveryCompleted>((_, emit) {
      if (state.status == AuthStatus.passwordRecovery) {
        _emit(emit, state.copyWith(status: AuthStatus.authenticated));
      }
    });
    on<AuthSignOutCancelled>(
      (_, emit) => emit(state.copyWith(clearPending: true)),
    );
  }

  final AuthRepository _auth;
  final UserDataRepository _userData;
  final SessionUser _sessionUser;
  final AuthStatusNotifier _statusNotifier;
  StreamSubscription<AuthChange>? _subscription;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final restored = RestoreSession(_auth)();
    await _apply(AuthChange(user: restored), emit);
    await _subscription?.cancel();
    _subscription = _auth.changes.listen((c) => add(_AuthChanged(c)));
  }

  Future<void> _onChanged(_AuthChanged event, Emitter<AuthState> emit) =>
      _apply(event.change, emit);

  Future<void> _apply(AuthChange change, Emitter<AuthState> emit) async {
    final user = change.user;
    if (user == null) {
      _sessionUser.id = null;
      _emit(
        emit,
        state.copyWith(status: AuthStatus.unauthenticated, clearUser: true),
      );
      return;
    }

    final isNewUser = state.user?.id != user.id;
    _sessionUser.id = user.id;
    if (isNewUser) {
      try {
        await _userData.initialize(user.id);
      } on Object catch (e, s) {
        // Offline or temporary failure: continue with cached data; the next
        // sign-in or sync retries. Never block the user here.
        AppLogger.error('User data initialization failed', e, s);
      }
    }
    _emit(
      emit,
      state.copyWith(
        status: change.isPasswordRecovery
            ? AuthStatus.passwordRecovery
            : (state.status == AuthStatus.passwordRecovery && !isNewUser
                  ? AuthStatus.passwordRecovery
                  : AuthStatus.authenticated),
        user: user,
      ),
    );
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    final userId = state.user?.id;
    if (userId == null) return;
    if (!event.confirmed) {
      final pending = await _userData.pendingChangeCount(userId);
      if (pending > 0) {
        emit(state.copyWith(pendingChangesBeforeSignOut: pending));
        return;
      }
    }
    try {
      await SignOut(_auth, _userData)();
      _sessionUser.id = null;
      _emit(
        emit,
        state.copyWith(
          status: AuthStatus.unauthenticated,
          clearUser: true,
          clearPending: true,
        ),
      );
    } on AuthFailure catch (f) {
      emit(state.copyWith(clearPending: true, signOutError: f.type));
    }
  }

  Future<void> _onDeleteAccount(
    AuthDeleteAccountRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.user == null || state.deletingAccount) return;
    emit(state.copyWith(deletingAccount: true));
    try {
      await DeleteAccount(_auth, _userData)();
      _sessionUser.id = null;
      _emit(
        emit,
        state.copyWith(
          status: AuthStatus.unauthenticated,
          clearUser: true,
          clearPending: true,
        ),
      );
    } on AuthFailure catch (f) {
      emit(state.copyWith(deleteAccountError: f.type));
    }
  }

  void _emit(Emitter<AuthState> emit, AuthState next) {
    emit(next);
    _statusNotifier.value = next.status;
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
