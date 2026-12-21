import 'package:daily_expenses_tracker/app/theme/app_colors.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/core/widgets/app_button.dart';
import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:daily_expenses_tracker/core/widgets/error_view.dart';
import 'package:daily_expenses_tracker/core/widgets/loading_view.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/transaction_rules.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/bloc/transaction_form_bloc.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/widgets/amount_keypad.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/widgets/delete_confirmation.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/widgets/transaction_error_text.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// What the form finished with, returned to the opener (T33).
enum TransactionFormResult { saved, deleted }

/// Add/edit transaction form (T32, T37). Expects a [TransactionFormBloc]
/// that has received [TransactionFormStarted].
class TransactionFormPage extends StatelessWidget {
  const TransactionFormPage({required this.onDone, super.key});

  final ValueChanged<TransactionFormResult> onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<TransactionFormBloc, TransactionFormState>(
      listenWhen: (a, b) =>
          a.status != b.status || (b.saveFailed && !a.saveFailed),
      listener: (context, state) {
        switch (state.status) {
          case TransactionFormStatus.saved:
            onDone(TransactionFormResult.saved);
          case TransactionFormStatus.deleted:
            onDone(TransactionFormResult.deleted);
          case _ when state.saveFailed:
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.unexpectedError)),
            );
          case _:
        }
      },
      builder: (context, state) {
        final title = Text(
          state.isEditing ? l10n.editTransaction : l10n.addTransaction,
        );
        return Scaffold(
          appBar: AppBar(
            title: title,
            actions: [
              if (state.isEditing)
                IconButton(
                  key: const Key('transactionForm.delete'),
                  tooltip: l10n.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: state.status == TransactionFormStatus.ready
                      ? () async {
                          final bloc = context.read<TransactionFormBloc>();
                          if (await confirmDeleteTransaction(context)) {
                            bloc.add(const TransactionDeleteConfirmed());
                          }
                        }
                      : null,
                ),
            ],
          ),
          body: switch (state.status) {
            TransactionFormStatus.loading => const LoadingView(),
            TransactionFormStatus.notFound => EmptyState(
              icon: Icons.search_off,
              title: l10n.errorTransactionNotFound,
            ),
            TransactionFormStatus.loadFailure => ErrorView(
              message: l10n.unexpectedError,
            ),
            _ => _FormBody(state: state),
          },
        );
      },
    );
  }
}

class _FormBody extends StatelessWidget {
  const _FormBody({required this.state});

  final TransactionFormState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<TransactionFormBloc>();
    final colors = AppSemanticColors.of(context);
    final errors = state.showErrors ? state.errors : <TransactionError>{};
    String? errorFor(Iterable<TransactionError> candidates) {
      for (final e in candidates) {
        if (errors.contains(e)) return transactionErrorMessage(l10n, e);
      }
      return null;
    }

    final amountError = errorFor(const [
      TransactionError.amountRequired,
      TransactionError.amountNotPositive,
      TransactionError.amountTooLarge,
      TransactionError.currencyMismatch,
    ]);
    final categoryError = errorFor(const [
      TransactionError.categoryRequired,
      TransactionError.categoryTypeMismatch,
      TransactionError.categoryInactive,
    ]);
    final walletError = errorFor(const [TransactionError.walletRequired]);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<TransactionType>(
            key: const Key('transactionForm.type'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: TransactionType.expense,
                label: Text(l10n.expense),
                icon: Icon(Icons.keyboard_arrow_down, color: colors.expense),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: Text(l10n.income),
                icon: Icon(Icons.keyboard_arrow_up, color: colors.income),
              ),
            ],
            selected: {state.type},
            onSelectionChanged: (s) =>
                bloc.add(TransactionTypeChanged(s.first)),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AmountDisplay(
          text: state.amountText,
          currencyCode: state.currency.code,
          color: state.type == TransactionType.income
              ? colors.income
              : Theme.of(context).colorScheme.onSurface,
          errorText: amountError,
        ),
        const SizedBox(height: AppSpacing.sm),
        AmountKeypad(
          allowDecimal: state.currency.decimals > 0,
          onKey: (k) => bloc.add(TransactionAmountKeyPressed(k)),
        ),
        const SizedBox(height: AppSpacing.lg),
        _Label(l10n.transactionCategory),
        HierarchicalCategoryPicker(
          key: const Key('transactionForm.categoryPicker'),
          categories: state.pickerCategories,
          browsePath: state.browsePath,
          selectedPath: state.selectedPath,
          selectedId: state.categoryId,
          hasChildren: state.hasPickerChildren,
          isEnabled: state.isSelectable,
          onSelected: (c) => bloc.add(TransactionCategorySelected(c.id)),
          onBrowse: (id) => bloc.add(TransactionCategoryBrowsed(id)),
        ),
        if (categoryError != null) _ErrorLine(categoryError),
        const SizedBox(height: AppSpacing.lg),
        _DateTimeRow(state: state),
        if (state.wallets.length > 1) ...[
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            key: const Key('transactionForm.wallet'),
            initialValue: state.walletId,
            decoration: InputDecoration(labelText: l10n.transactionWallet),
            items: [
              for (final w in state.wallets)
                DropdownMenuItem(value: w.id, child: Text(w.name)),
            ],
            onChanged: (id) {
              if (id != null) bloc.add(TransactionWalletSelected(id));
            },
          ),
        ],
        if (walletError != null) _ErrorLine(walletError),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          key: const Key('transactionForm.title'),
          initialValue: state.title,
          maxLength: TransactionRules.maxTitleLength,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.transactionTitle,
            errorText: errorFor(const [TransactionError.titleTooLong]),
          ),
          onChanged: (v) => bloc.add(TransactionTitleChanged(v)),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          key: const Key('transactionForm.notes'),
          initialValue: state.notes,
          maxLength: TransactionRules.maxNotesLength,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: l10n.transactionNotes,
            errorText: errorFor(const [TransactionError.notesTooLong]),
          ),
          onChanged: (v) => bloc.add(TransactionNotesChanged(v)),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          key: const Key('transactionForm.save'),
          label: l10n.save,
          isLoading: state.status == TransactionFormStatus.submitting,
          onPressed: state.canSubmit
              ? () => bloc.add(const TransactionFormSubmitted())
              : null,
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _DateTimeRow extends StatelessWidget {
  const _DateTimeRow({required this.state});

  final TransactionFormState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<TransactionFormBloc>();
    final dates = DateFormatter(Localizations.localeOf(context).toString());
    final at = state.occurredAt;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('transactionForm.date'),
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(dates.mediumDate(at)),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: at,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
                helpText: l10n.transactionDate,
              );
              if (picked != null) {
                bloc.add(
                  TransactionDateChanged(
                    DateTime(
                      picked.year,
                      picked.month,
                      picked.day,
                      at.hour,
                      at.minute,
                    ),
                  ),
                );
              }
            },
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('transactionForm.time'),
            icon: const Icon(Icons.schedule),
            label: Text(dates.time(at)),
            onPressed: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(at),
                helpText: l10n.transactionTime,
              );
              if (picked != null) {
                bloc.add(
                  TransactionDateChanged(
                    DateTime(
                      at.year,
                      at.month,
                      at.day,
                      picked.hour,
                      picked.minute,
                    ),
                  ),
                );
              }
            },
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.error,
      ),
    ),
  );
}

/// Shows a snackbar for a finished form on the page that opened it.
void showTransactionResult(BuildContext context, TransactionFormResult r) {
  final l10n = AppLocalizations.of(context);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        r == TransactionFormResult.saved
            ? l10n.transactionSaved
            : l10n.transactionDeleted,
      ),
    ),
  );
}
