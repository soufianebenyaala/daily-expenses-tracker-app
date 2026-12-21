import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_rules.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

String budgetErrorMessage(AppLocalizations l10n, BudgetError e) => switch (e) {
  BudgetError.amountRequired => l10n.errorAmountRequired,
  BudgetError.amountNotPositive => l10n.errorAmountPositive,
  BudgetError.amountTooLarge => l10n.errorAmountTooLarge,
  BudgetError.currencyMismatch => l10n.errorCurrencyMismatch,
  BudgetError.invalidMonth => l10n.unexpectedError,
  BudgetError.categoryInvalid => l10n.errorBudgetCategory,
};

/// Bottom sheet to set or edit the month's limit (T45). [onSave] returns
/// the validation errors; the sheet closes when there are none.
Future<void> showBudgetAmountSheet(
  BuildContext context, {
  required String title,
  required Currency currency,
  required Money? initial,
  required Future<Set<BudgetError>> Function(Money? amount) onSave,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _BudgetSheet(
    title: title,
    currency: currency,
    initial: initial,
    onSave: onSave,
  ),
);

class _BudgetSheet extends StatefulWidget {
  const _BudgetSheet({
    required this.title,
    required this.currency,
    required this.initial,
    required this.onSave,
  });

  final String title;
  final Currency currency;
  final Money? initial;
  final Future<Set<BudgetError>> Function(Money? amount) onSave;

  @override
  State<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends State<_BudgetSheet> {
  late final _controller = TextEditingController(
    text: widget.initial?.toDecimalString() ?? '',
  );
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final text = _controller.text.trim();
    final amount = text.isEmpty ? null : Money.tryParse(text, widget.currency);
    if (text.isNotEmpty && amount == null) {
      setState(() => _error = l10n.errorAmountRequired);
      return;
    }
    setState(() => _saving = true);
    final errors = await widget.onSave(amount);
    if (!mounted) return;
    if (errors.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = false;
      _error = budgetErrorMessage(l10n, errors.first);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('budget.amount'),
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
            ],
            textInputAction: TextInputAction.done,
            style: Theme.of(context).textTheme.headlineSmall,
            decoration: InputDecoration(
              labelText: l10n.budgetAmountLabel,
              suffixText: widget.currency.code,
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const Key('budget.save'),
            onPressed: _saving ? null : _submit,
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
