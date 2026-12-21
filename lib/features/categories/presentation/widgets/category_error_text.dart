import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';

/// User-facing message for a [CategoryError].
String categoryErrorMessage(AppLocalizations l10n, CategoryError error) =>
    switch (error) {
      CategoryError.nameRequired => l10n.errorCategoryNameRequired,
      CategoryError.nameTooLong => l10n.errorCategoryNameTooLong,
      CategoryError.duplicateName => l10n.errorCategoryDuplicate,
      CategoryError.systemCategoryReadOnly => l10n.errorCategoryReadOnly,
      CategoryError.typeChangeNotAllowed => l10n.categoryTypeLocked,
      CategoryError.parentNotFound => l10n.errorCategoryParentNotFound,
      CategoryError.parentTypeMismatch => l10n.errorCategoryParentType,
      CategoryError.circularParent => l10n.errorCategoryCircular,
      CategoryError.hasSubcategories ||
      CategoryError.hasTransactions ||
      CategoryError.hasBudgets => l10n.cannotDeleteCategoryTitle,
      CategoryError.invalidIcon ||
      CategoryError.invalidColor => l10n.unexpectedError,
    };
