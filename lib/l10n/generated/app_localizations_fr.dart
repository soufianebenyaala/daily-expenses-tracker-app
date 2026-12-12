// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Dépenses quotidiennes';

  @override
  String get tabHome => 'Accueil';

  @override
  String get tabTransactions => 'Transactions';

  @override
  String get tabStatistics => 'Statistiques';

  @override
  String get tabBudgets => 'Budgets';

  @override
  String get tabSettings => 'Paramètres';

  @override
  String get addTransaction => 'Ajouter une transaction';

  @override
  String get editTransaction => 'Modifier la transaction';

  @override
  String get signIn => 'Se connecter';

  @override
  String get signUp => 'Créer un compte';

  @override
  String get resetPassword => 'Réinitialiser le mot de passe';

  @override
  String get loading => 'Chargement…';

  @override
  String get retry => 'Réessayer';

  @override
  String get comingSoonTitle => 'Bientôt disponible';

  @override
  String get comingSoonMessage => 'Cet écran n\'est pas encore prêt.';

  @override
  String get startupErrorTitle => 'L\'application n\'a pas pu démarrer';

  @override
  String get configErrorTitle => 'Erreur de configuration de l\'application';

  @override
  String get configErrorHint =>
      'Lancez l\'application avec --dart-define-from-file=env/dev.json. Voir env/README.md.';

  @override
  String get unexpectedError =>
      'Une erreur s\'est produite. Veuillez réessayer.';

  @override
  String get back => 'Retour';
}
