import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/widgets/app_button.dart';
import 'package:daily_expenses_tracker/core/widgets/app_text_field.dart';
import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:daily_expenses_tracker/core/widgets/loading_view.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/cubit/category_form_cubit.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_error_text.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_tree_sheet.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Create or edit a custom category (T28). Expects a [CategoryFormCubit].
class CategoryFormPage extends StatefulWidget {
  const CategoryFormPage({required this.onDone, super.key});

  /// Called after a successful save.
  final VoidCallback onDone;

  @override
  State<CategoryFormPage> createState() => _CategoryFormPageState();
}

class _CategoryFormPageState extends State<CategoryFormPage> {
  late final TextEditingController _name = TextEditingController(
    text: context.read<CategoryFormCubit>().state.draft.name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _nameError(AppLocalizations l10n, CategoryFormState state) {
    if (!state.showErrors) return null;
    for (final e in const [
      CategoryError.nameRequired,
      CategoryError.nameTooLong,
      CategoryError.duplicateName,
    ]) {
      if (state.errors.contains(e)) return categoryErrorMessage(l10n, e);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<CategoryFormCubit>();
    return BlocConsumer<CategoryFormCubit, CategoryFormState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == CategoryFormStatus.saved) widget.onDone();
      },
      builder: (context, state) {
        final otherError = state.showErrors
            ? state.errors
                  .where(
                    (e) =>
                        e == CategoryError.systemCategoryReadOnly ||
                        e == CategoryError.typeChangeNotAllowed ||
                        e == CategoryError.parentNotFound ||
                        e == CategoryError.parentTypeMismatch ||
                        e == CategoryError.circularParent,
                  )
                  .firstOrNull
            : null;
        return Scaffold(
          appBar: AppBar(
            title: Text(state.isEditing ? l10n.editCategory : l10n.newCategory),
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Center(
                child: CategoryAvatar(
                  icon: state.draft.icon,
                  color: state.draft.color,
                  size: 64,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                key: const Key('categoryForm.name'),
                label: l10n.categoryName,
                controller: _name,
                textInputAction: TextInputAction.done,
                errorText: _nameError(l10n, state),
                onChanged: cubit.nameChanged,
              ),
              const SizedBox(height: AppSpacing.lg),
              SegmentedButton<TransactionType>(
                key: const Key('categoryForm.type'),
                segments: [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text(l10n.expense),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text(l10n.income),
                  ),
                ],
                selected: {state.draft.type},
                onSelectionChanged: state.isEditing
                    ? null
                    : (s) => cubit.typeChanged(s.first),
              ),
              if (state.isEditing)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    l10n.categoryTypeLocked,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (state.categories != null) ...[
                const SizedBox(height: AppSpacing.md),
                _ParentField(state: state),
              ],
              const SizedBox(height: AppSpacing.lg),
              _SectionTitle(l10n.categoryIcon),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final icon in CategoryRules.icons)
                    _Choice(
                      key: Key('categoryForm.icon.$icon'),
                      selected: icon == state.draft.icon,
                      onTap: () => cubit.iconChanged(icon),
                      semanticLabel: icon,
                      child: Icon(categoryIcon(icon)),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _SectionTitle(l10n.categoryColor),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final color in CategoryRules.palette)
                    _Choice(
                      key: Key('categoryForm.color.$color'),
                      selected: color == state.draft.color,
                      onTap: () => cubit.colorChanged(color),
                      semanticLabel: color,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: categoryColor(color),
                      ),
                    ),
                ],
              ),
              if (otherError != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  categoryErrorMessage(l10n, otherError),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                key: const Key('categoryForm.save'),
                label: l10n.save,
                isLoading: state.status == CategoryFormStatus.submitting,
                onPressed: cubit.submit,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Shows the parent path (or "top level") and opens the hierarchical
/// parent picker.
class _ParentField extends StatelessWidget {
  const _ParentField({required this.state});

  final CategoryFormState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<CategoryFormCubit>();
    final parentId = state.draft.parentId;
    final parent = parentId == null ? null : state.tree[parentId];
    return InputDecorator(
      decoration: InputDecoration(
        labelText: l10n.parentCategory,
        contentPadding: EdgeInsets.zero,
      ),
      child: ListTile(
        key: const Key('categoryForm.parent'),
        contentPadding: const EdgeInsetsDirectional.only(start: AppSpacing.sm),
        leading: parent == null
            ? const Icon(Icons.vertical_align_top)
            : CategoryAvatar(icon: parent.icon, color: parent.color, size: 32),
        title: Text(
          parentId == null
              ? l10n.noParentCategory
              : categoryPathLabel(state.tree, parentId, l10n),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          final choice = await showCategoryTreeSheet(
            context,
            title: l10n.selectParentCategory,
            entries: state.parentOptions,
            selectedId: parentId,
            noneLabel: l10n.noParentCategory,
          );
          if (choice != null) cubit.parentChanged(choice.categoryId);
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.onTap,
    required this.semanticLabel,
    required this.child,
    super.key,
  });

  final bool selected;
  final VoidCallback onTap;
  final String semanticLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: semanticLabel,
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: onTap,
        child: Container(
          width: kMinTouchTarget,
          height: kMinTouchTarget,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Loads a category by id before showing the edit form.
class CategoryEditLoader extends StatefulWidget {
  const CategoryEditLoader({
    required this.load,
    required this.builder,
    super.key,
  });

  final Future<Category?> Function() load;
  final Widget Function(Category category) builder;

  @override
  State<CategoryEditLoader> createState() => _CategoryEditLoaderState();
}

class _CategoryEditLoaderState extends State<CategoryEditLoader> {
  late final Future<Category?> _future = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<Category?>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: LoadingView());
      }
      final category = snapshot.data;
      if (category == null || category.isSystem) {
        return Scaffold(
          appBar: AppBar(),
          body: EmptyState(
            title: AppLocalizations.of(context).errorCategoryReadOnly,
          ),
        );
      }
      return widget.builder(category);
    },
  );
}
