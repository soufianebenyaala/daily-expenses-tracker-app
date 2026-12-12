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

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Mot de passe';

  @override
  String get confirmPassword => 'Confirmer le mot de passe';

  @override
  String get newPassword => 'Nouveau mot de passe';

  @override
  String get noAccountPrompt => 'Pas encore de compte ? Créez-en un';

  @override
  String get haveAccountPrompt => 'Vous avez déjà un compte ? Connectez-vous';

  @override
  String get forgotPassword => 'Mot de passe oublié ?';

  @override
  String get sendResetLink => 'Envoyer le lien';

  @override
  String get resetPasswordIntro =>
      'Saisissez votre e-mail et nous vous enverrons un lien pour choisir un nouveau mot de passe.';

  @override
  String get resetLinkSent =>
      'Si un compte existe pour cet e-mail, un lien de réinitialisation a été envoyé.';

  @override
  String get checkEmailTitle => 'Vérifiez vos e-mails';

  @override
  String get checkEmailMessage =>
      'Nous vous avons envoyé un lien pour confirmer votre compte. Ouvrez-le sur ce téléphone, puis connectez-vous.';

  @override
  String get backToSignIn => 'Retour à la connexion';

  @override
  String get choosePasswordTitle => 'Choisissez un nouveau mot de passe';

  @override
  String get savePassword => 'Enregistrer';

  @override
  String get passwordUpdated => 'Votre mot de passe a été mis à jour.';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get signOutConfirmTitle =>
      'Se déconnecter et supprimer les données non synchronisées ?';

  @override
  String get cancel => 'Annuler';

  @override
  String get accountSection => 'Compte';

  @override
  String get validationEmail => 'Saisissez une adresse e-mail valide.';

  @override
  String get validationPasswordRequired => 'Saisissez votre mot de passe.';

  @override
  String get validationPasswordRules =>
      'Utilisez au moins 8 caractères avec une lettre et un chiffre.';

  @override
  String get validationPasswordsMatch =>
      'Les mots de passe ne correspondent pas.';

  @override
  String get errorInvalidCredentials => 'E-mail ou mot de passe incorrect.';

  @override
  String get errorEmailNotConfirmed =>
      'Veuillez d\'abord confirmer votre e-mail. Consultez votre boîte de réception.';

  @override
  String get errorEmailInUse => 'Un compte existe déjà avec cet e-mail.';

  @override
  String get errorWeakPassword =>
      'Ce mot de passe est trop faible. Utilisez au moins 8 caractères avec une lettre et un chiffre.';

  @override
  String get errorRateLimited =>
      'Trop de tentatives. Patientez un instant puis réessayez.';

  @override
  String get errorNetwork =>
      'Pas de connexion. Vérifiez votre accès internet et réessayez.';

  @override
  String get errorSessionExpired =>
      'Votre session a expiré. Veuillez vous reconnecter.';

  @override
  String signOutConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count modifications ne sont pas encore synchronisées. La déconnexion les supprimera de cet appareil.',
      one: '1 modification n\'est pas encore synchronisée. La déconnexion la supprimera de cet appareil.',
    );
    return '$_temp0';
  }

  @override
  String signedInAs(String email) {
    return 'Connecté en tant que $email';
  }

  @override
  String get categories => 'Catégories';

  @override
  String get newCategory => 'Nouvelle catégorie';

  @override
  String get editCategory => 'Modifier la catégorie';

  @override
  String get categoryName => 'Nom';

  @override
  String get categoryIcon => 'Icône';

  @override
  String get categoryColor => 'Couleur';

  @override
  String get expense => 'Dépense';

  @override
  String get income => 'Revenu';

  @override
  String get save => 'Enregistrer';

  @override
  String get deactivate => 'Désactiver';

  @override
  String get reactivate => 'Réactiver';

  @override
  String get inactiveCategories => 'Inactives';

  @override
  String get defaultCategoryBadge => 'Par défaut';

  @override
  String get categoryDeactivated =>
      'Catégorie désactivée. Les transactions passées la conservent.';

  @override
  String get categoryTypeLocked =>
      'Le type ne peut plus être modifié après la création.';

  @override
  String get errorCategoryNameRequired => 'Saisissez un nom.';

  @override
  String get errorCategoryNameTooLong => 'Utilisez 30 caractères maximum.';

  @override
  String get errorCategoryDuplicate =>
      'Vous avez déjà une catégorie active portant ce nom.';

  @override
  String get errorCategoryReadOnly =>
      'Les catégories par défaut ne peuvent pas être modifiées.';

  @override
  String get noCategories => 'Aucune catégorie pour le moment.';

  @override
  String get catFood => 'Alimentation';

  @override
  String get catTransport => 'Transport';

  @override
  String get catShopping => 'Shopping';

  @override
  String get catBills => 'Factures';

  @override
  String get catHealth => 'Santé';

  @override
  String get catEntertainment => 'Loisirs';

  @override
  String get catEducation => 'Éducation';

  @override
  String get catOther => 'Autre';

  @override
  String get catSalary => 'Salaire';

  @override
  String get catFreelance => 'Freelance';

  @override
  String get catGift => 'Cadeau';

  @override
  String get catOtherIncome => 'Autres revenus';
}
