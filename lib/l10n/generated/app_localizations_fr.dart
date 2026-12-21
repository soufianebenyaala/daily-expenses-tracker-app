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

  @override
  String get transactionAmount => 'Montant';

  @override
  String get transactionCategory => 'Catégorie';

  @override
  String get transactionWallet => 'Portefeuille';

  @override
  String get transactionTitle => 'Titre (facultatif)';

  @override
  String get transactionNotes => 'Notes (facultatif)';

  @override
  String get transactionDate => 'Date';

  @override
  String get transactionTime => 'Heure';

  @override
  String get delete => 'Supprimer';

  @override
  String get deleteTransactionTitle => 'Supprimer cette opération ?';

  @override
  String get deleteTransactionMessage =>
      'Elle sera retirée de l\'historique, des totaux et des budgets.';

  @override
  String get transactionDeleted => 'Opération supprimée';

  @override
  String get transactionSaved => 'Opération enregistrée';

  @override
  String get errorAmountRequired => 'Saisissez un montant.';

  @override
  String get errorAmountPositive => 'Le montant doit être supérieur à zéro.';

  @override
  String get errorAmountTooLarge => 'Ce montant est trop élevé.';

  @override
  String get errorCategoryRequired => 'Choisissez une catégorie.';

  @override
  String get errorCategoryTypeMismatch =>
      'Cette catégorie ne correspond pas au type d\'opération.';

  @override
  String get errorCategoryInactive =>
      'Cette catégorie est désactivée. Choisissez-en une autre.';

  @override
  String get errorCurrencyMismatch =>
      'La devise doit correspondre à celle du portefeuille.';

  @override
  String get errorWalletRequired =>
      'Aucun portefeuille trouvé. Déconnectez-vous puis reconnectez-vous pour le restaurer.';

  @override
  String get errorTitleTooLong => 'Utilisez 100 caractères au maximum.';

  @override
  String get errorNotesTooLong => 'Utilisez 500 caractères au maximum.';

  @override
  String get errorTransactionNotFound => 'Cette opération n\'existe plus.';

  @override
  String get searchTransactions => 'Rechercher dans les titres ou notes';

  @override
  String get filters => 'Filtres';

  @override
  String get clearFilters => 'Effacer les filtres';

  @override
  String get allTypes => 'Tout';

  @override
  String get allCategories => 'Toutes les catégories';

  @override
  String get dateRange => 'Période';

  @override
  String get anyDate => 'Toutes les dates';

  @override
  String get apply => 'Appliquer';

  @override
  String get noTransactions => 'Aucune opération pour le moment';

  @override
  String get noTransactionsHint =>
      'Touchez + pour ajouter votre première dépense ou recette.';

  @override
  String get noMatchingTransactions =>
      'Aucune opération ne correspond à ces filtres.';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get yesterday => 'Hier';

  @override
  String get keypadBackspace => 'Effacer le dernier chiffre';

  @override
  String get keypadDecimal => 'Séparateur décimal';

  @override
  String dateRangeValue(String start, String end) {
    return '$start – $end';
  }

  @override
  String get balance => 'Solde';

  @override
  String get monthIncome => 'Recettes';

  @override
  String get monthExpenses => 'Dépenses';

  @override
  String get netCashFlow => 'Solde du mois';

  @override
  String get monthlyBudget => 'Budget mensuel';

  @override
  String get noBudget => 'Aucun budget défini pour ce mois.';

  @override
  String get setBudget => 'Définir un budget';

  @override
  String get spendingByCategory => 'Dépenses par catégorie';

  @override
  String get noSpending => 'Aucune dépense ce mois-ci.';

  @override
  String get recentTransactions => 'Opérations récentes';

  @override
  String get seeAll => 'Tout voir';

  @override
  String get noTransactionsThisMonth => 'Aucune opération ce mois-ci.';

  @override
  String get previousMonth => 'Mois précédent';

  @override
  String get nextMonth => 'Mois suivant';

  @override
  String get noWalletTitle => 'Aucun portefeuille';

  @override
  String get noWalletMessage =>
      'Déconnectez-vous puis reconnectez-vous pour restaurer votre portefeuille Espèces.';

  @override
  String budgetRemaining(String amount, String limit) {
    return 'Reste $amount sur $limit';
  }

  @override
  String budgetOver(String amount) {
    return 'Dépassement de $amount';
  }

  @override
  String budgetUsedPercent(String percent) {
    return '$percent % utilisé';
  }

  @override
  String get budgetSpent => 'Dépensé';

  @override
  String get budgetRemainingLabel => 'Restant';

  @override
  String get budgetLimit => 'Plafond';

  @override
  String get overBudgetBy => 'Dépassement';

  @override
  String get editBudget => 'Modifier le budget';

  @override
  String get removeBudget => 'Supprimer le budget';

  @override
  String get remove => 'Supprimer';

  @override
  String get budgetAmountLabel => 'Plafond de dépenses mensuel';

  @override
  String get noBudgetTitle => 'Aucun budget pour ce mois';

  @override
  String get noBudgetMessage =>
      'Définissez un plafond pour voir ce qui reste. Seules les dépenses comptent.';

  @override
  String get budgetSaved => 'Budget enregistré';

  @override
  String get budgetRemoved => 'Budget supprimé';

  @override
  String get removeBudgetMessage =>
      'Vos dépenses sont conservées. Seul le plafond est supprimé.';

  @override
  String budgetForMonth(String month) {
    return 'Budget de $month';
  }

  @override
  String spentThisMonth(String amount) {
    return 'Dépensé ce mois-ci : $amount';
  }

  @override
  String get statsCategoryDistribution => 'Dépenses par catégorie';

  @override
  String get statsIncomeVsExpenses => 'Recettes et dépenses';

  @override
  String get statsDaily => 'Par jour';

  @override
  String get statsMonthly => 'Par mois';

  @override
  String get statsNoTrend => 'Aucune recette ni dépense sur cette période.';

  @override
  String get statsVsLastMonth => 'Par rapport au mois dernier';

  @override
  String get comparisonUnchanged =>
      'Les dépenses sont identiques au mois dernier.';

  @override
  String get comparisonNoPrevious =>
      'Aucune dépense le mois dernier pour comparer.';

  @override
  String comparisonIncreased(String percent, String amount) {
    return 'Les dépenses ont augmenté de $percent % ($amount).';
  }

  @override
  String comparisonDecreased(String percent, String amount) {
    return 'Les dépenses ont baissé de $percent % ($amount).';
  }

  @override
  String categoryShare(String category, String amount, String percent) {
    return '$category : $amount, $percent %';
  }

  @override
  String trendSummary(String income, String expenses) {
    return 'Total des recettes $income, total des dépenses $expenses.';
  }

  @override
  String get syncTitle => 'Synchronisation';

  @override
  String get syncSyncing => 'Synchronisation…';

  @override
  String get syncAllSynced =>
      'Toutes les modifications sont enregistrées dans votre compte.';

  @override
  String get syncOffline =>
      'Vous êtes hors ligne. Les modifications restent sur ce téléphone et seront synchronisées au retour de la connexion.';

  @override
  String get syncNotYet => 'Pas encore synchronisé.';

  @override
  String get syncNow => 'Synchroniser';

  @override
  String get syncRetry => 'Réessayer';

  @override
  String get syncFailedHint =>
      'Vos modifications restent sur ce téléphone. Réessayez plus tard.';

  @override
  String syncLastSynced(String time) {
    return 'Dernière synchronisation $time';
  }

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications en attente de synchronisation.',
      one: '1 modification en attente de synchronisation.',
    );
    return '$_temp0';
  }

  @override
  String syncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications n\'ont pas pu être synchronisées.',
      one: '1 modification n\'a pas pu être synchronisée.',
    );
    return '$_temp0';
  }

  @override
  String get preferencesSection => 'Préférences';

  @override
  String get currencyLabel => 'Devise';

  @override
  String get languageLabel => 'Langue';

  @override
  String get themeLabel => 'Thème';

  @override
  String get themeSystem => 'Comme l\'appareil';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get firstDayOfWeekLabel => 'Premier jour de la semaine';

  @override
  String get currencyKeepTitle => 'Les montants existants gardent leur devise';

  @override
  String currencyKeepMessage(String walletCurrency, String newCurrency) {
    return 'Votre portefeuille contient déjà des montants en $walletCurrency. Ils restent en $walletCurrency et ne sont pas convertis. $newCurrency sera utilisée pour les nouveaux portefeuilles.';
  }

  @override
  String currencyWalletChanged(String currency) {
    return 'Votre portefeuille utilise maintenant $currency.';
  }

  @override
  String get changeAction => 'Modifier';

  @override
  String get settingsSaveFailed =>
      'Impossible d\'enregistrer ce réglage. Réessayez.';

  @override
  String get thisWeek => 'Cette semaine';

  @override
  String get privacyTitle => 'Confidentialité et données';

  @override
  String get privacyLocalTitle => 'Sur ce téléphone';

  @override
  String get privacyLocalBody =>
      'Vos transactions, catégories, budgets et réglages sont d\'abord enregistrés sur ce téléphone, l\'application fonctionne donc sans connexion.';

  @override
  String get privacyCloudTitle => 'Dans votre compte';

  @override
  String get privacyCloudBody =>
      'Lorsque vous êtes en ligne, ces données sont copiées dans votre compte en ligne (Supabase, dans l\'UE) pour être sauvegardées et disponibles sur vos autres appareils. Vous seul pouvez les lire : chaque enregistrement est lié à votre compte.';

  @override
  String get privacySignOutTitle => 'Quand vous vous déconnectez';

  @override
  String get privacySignOutBody =>
      'La copie sur ce téléphone est supprimée, la personne suivante qui se connecte ne peut donc pas voir vos données. Les modifications pas encore synchronisées seraient perdues, et l\'application vous prévient avant.';

  @override
  String get privacyDeleteTitle => 'Supprimer votre compte';

  @override
  String get privacyDeleteBody =>
      'La suppression de votre compte l\'efface définitivement, avec toutes ses données, du cloud et de ce téléphone. C\'est irréversible.';

  @override
  String get deleteAccount => 'Supprimer le compte';

  @override
  String get deleteAccountConfirmTitle => 'Supprimer votre compte ?';

  @override
  String get deleteAccountConfirmCheck =>
      'Je comprends que toutes mes transactions, catégories et budgets seront supprimés définitivement.';

  @override
  String get deleteAccountFailed =>
      'Impossible de supprimer votre compte. Vérifiez votre connexion et réessayez. Rien n\'a été supprimé.';

  @override
  String get addSubcategory => 'Ajouter une sous-catégorie';

  @override
  String get parentCategory => 'Catégorie parente';

  @override
  String get subcategory => 'Sous-catégorie';

  @override
  String get selectParentCategory => 'Choisir la catégorie parente';

  @override
  String get noParentCategory => 'Aucune (catégorie principale)';

  @override
  String get noSubcategories => 'Aucune sous-catégorie';

  @override
  String get moveCategory => 'Déplacer la catégorie';

  @override
  String get categoryMoved => 'Catégorie déplacée.';

  @override
  String get deleteCategory => 'Supprimer la catégorie';

  @override
  String deleteCategoryConfirm(String name) {
    return 'Supprimer « $name » ? Cette action est irréversible.';
  }

  @override
  String get categoryDeleted => 'Catégorie supprimée.';

  @override
  String get cannotDeleteCategoryTitle =>
      'Impossible de supprimer cette catégorie';

  @override
  String deleteBlockedSubcategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Elle contient $count sous-catégories. Déplacez-les ou supprimez-les d\'abord.',
      one: 'Elle contient 1 sous-catégorie. Déplacez-la ou supprimez-la d\'abord.',
    );
    return '$_temp0';
  }

  @override
  String deleteBlockedTransactions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions l\'utilisent.',
      one: '1 transaction l\'utilise.',
    );
    return '$_temp0';
  }

  @override
  String deleteBlockedBudgets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count budgets l\'utilisent.',
      one: '1 budget l\'utilise.',
    );
    return '$_temp0';
  }

  @override
  String get deleteBlockedHint =>
      'Les transactions et les budgets ne sont jamais supprimés avec une catégorie. Vous pouvez plutôt la désactiver : elle disparaît des nouvelles transactions et garde son historique.';

  @override
  String get categoryHierarchy => 'Hiérarchie des catégories';

  @override
  String get categoryPath => 'Chemin de la catégorie';

  @override
  String expandCategory(String name) {
    return 'Développer $name';
  }

  @override
  String collapseCategory(String name) {
    return 'Réduire $name';
  }

  @override
  String subcategoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sous-catégories',
      one: '1 sous-catégorie',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'Plus d\'actions';

  @override
  String get edit => 'Modifier';

  @override
  String get errorCategoryParentNotFound =>
      'La catégorie parente n\'existe plus.';

  @override
  String get errorCategoryParentType =>
      'Une sous-catégorie doit avoir le même type que sa catégorie parente.';

  @override
  String get errorCategoryCircular =>
      'Une catégorie ne peut pas être placée sous elle-même ou sous une de ses sous-catégories.';

  @override
  String categoryDirectAmount(String name) {
    return '$name (hors sous-catégorie)';
  }

  @override
  String get statsDrillDownHint =>
      'Touchez une catégorie pour voir ses sous-catégories.';

  @override
  String get categoryBudgets => 'Budgets par catégorie';

  @override
  String get categoryBudgetsHint =>
      'Le budget d\'une catégorie inclut ses sous-catégories.';

  @override
  String get addCategoryBudget => 'Ajouter un budget de catégorie';

  @override
  String get noCategoryBudgets => 'Aucun budget de catégorie ce mois-ci.';

  @override
  String categoryBudgetTitle(String category, String month) {
    return 'Budget $category pour $month';
  }

  @override
  String get selectCategory => 'Choisir une catégorie';

  @override
  String spentOfLimit(String spent, String limit) {
    return '$spent sur $limit';
  }

  @override
  String get errorBudgetCategory =>
      'Choisissez une catégorie de dépense active.';

  @override
  String get gotIt => 'OK';

  @override
  String get catFoodGroceries => 'Alimentation et courses';

  @override
  String get catVegetables => 'Légumes';

  @override
  String get catTomato => 'Tomate';

  @override
  String get catPotato => 'Pomme de terre';

  @override
  String get catOnion => 'Oignon';

  @override
  String get catPepper => 'Poivron';

  @override
  String get catFruits => 'Fruits';

  @override
  String get catApple => 'Pomme';

  @override
  String get catBanana => 'Banane';

  @override
  String get catOrange => 'Orange';

  @override
  String get catDates => 'Dattes';

  @override
  String get catDryFruits => 'Fruits secs';

  @override
  String get catAlmonds => 'Amandes';

  @override
  String get catWalnuts => 'Noix';

  @override
  String get catPistachios => 'Pistaches';

  @override
  String get catPeanuts => 'Cacahuètes';

  @override
  String get catRaisins => 'Raisins secs';

  @override
  String get catMeatPoultry => 'Viande et volaille';

  @override
  String get catEscalope => 'Escalope';

  @override
  String get catChicken => 'Poulet';

  @override
  String get catBakery => 'Boulangerie';

  @override
  String get catBread => 'Pain';

  @override
  String get catOtherGroceries => 'Autres courses';

  @override
  String get catEggs => 'Œufs';

  @override
  String get catFastFoodSnacks => 'Restauration rapide et snacks';

  @override
  String get catSweetSnacks => 'Snacks sucrés';

  @override
  String get catGaufre => 'Gaufre';

  @override
  String get catCrepes => 'Crêpes';

  @override
  String get catCookies => 'Cookies';

  @override
  String get catSandwiches => 'Sandwichs';

  @override
  String get catTunaSandwich => 'Sandwich thon';

  @override
  String get catSandwichAyari => 'Sandwich Ayari';

  @override
  String get catLocalSnacks => 'Snacks locaux';

  @override
  String get catJwajim => 'Jwajim';

  @override
  String get catDrinks => 'Boissons';

  @override
  String get catCoffee => 'Café';

  @override
  String get catDirectCoffee => 'Café direct';

  @override
  String get catEspresso => 'Express';

  @override
  String get catTea => 'Thé';

  @override
  String get catThe => 'Thé';

  @override
  String get catWater => 'Eau';

  @override
  String get catBottledWater => 'Eau en bouteille';

  @override
  String get catRestaurantsTraditional =>
      'Restaurants et cuisine traditionnelle';

  @override
  String get catGrilledChicken => 'Poulet grillé';

  @override
  String get catQuarterChicken => 'Quart de poulet';

  @override
  String get catTunisianDishes => 'Plats tunisiens';

  @override
  String get catOjjaEscalope => 'Ojja escalope';

  @override
  String get catPlatTunisien => 'Plat tunisien';

  @override
  String get catHouseholdBills => 'Factures du foyer';

  @override
  String get catHouseRent => 'Loyer';

  @override
  String get catElectricityBill => 'Facture d’électricité';

  @override
  String get catWaterBill => 'Facture d’eau';

  @override
  String get catInternetBill => 'Facture Internet';
}
