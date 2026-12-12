import 'package:daily_expenses_tracker/features/transactions/domain/transaction_rules.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';

String transactionErrorMessage(AppLocalizations l10n, TransactionError e) =>
    switch (e) {
      TransactionError.amountRequired => l10n.errorAmountRequired,
      TransactionError.amountNotPositive => l10n.errorAmountPositive,
      TransactionError.amountTooLarge => l10n.errorAmountTooLarge,
      TransactionError.walletRequired => l10n.errorWalletRequired,
      TransactionError.categoryRequired => l10n.errorCategoryRequired,
      TransactionError.categoryTypeMismatch => l10n.errorCategoryTypeMismatch,
      TransactionError.categoryInactive => l10n.errorCategoryInactive,
      TransactionError.currencyMismatch => l10n.errorCurrencyMismatch,
      TransactionError.titleTooLong => l10n.errorTitleTooLong,
      TransactionError.notesTooLong => l10n.errorNotesTooLong,
    };
