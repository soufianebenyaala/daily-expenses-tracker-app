import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';

/// Localized, user-safe message for an auth error.
String authErrorMessage(AppLocalizations l10n, AuthErrorType type) =>
    switch (type) {
      AuthErrorType.invalidCredentials => l10n.errorInvalidCredentials,
      AuthErrorType.emailNotConfirmed => l10n.errorEmailNotConfirmed,
      AuthErrorType.emailAlreadyInUse => l10n.errorEmailInUse,
      AuthErrorType.weakPassword => l10n.errorWeakPassword,
      AuthErrorType.invalidEmail => l10n.validationEmail,
      AuthErrorType.rateLimited => l10n.errorRateLimited,
      AuthErrorType.network => l10n.errorNetwork,
      AuthErrorType.sessionExpired => l10n.errorSessionExpired,
      AuthErrorType.unknown => l10n.unexpectedError,
    };
