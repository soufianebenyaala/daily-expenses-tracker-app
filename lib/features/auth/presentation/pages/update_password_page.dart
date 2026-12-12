import 'dart:async';

import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/widgets/app_button.dart';
import 'package:daily_expenses_tracker/core/widgets/app_text_field.dart';
import 'package:daily_expenses_tracker/features/auth/domain/auth_validators.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/cubit/auth_form_cubits.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/widgets/auth_error_text.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/widgets/auth_layout.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Shown after opening a password-reset link (T24). Expects an
/// [UpdatePasswordCubit] and the app's [AuthBloc].
class UpdatePasswordPage extends StatefulWidget {
  const UpdatePasswordPage({super.key});

  @override
  State<UpdatePasswordPage> createState() => _UpdatePasswordPageState();
}

class _UpdatePasswordPageState extends State<UpdatePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    unawaited(context.read<UpdatePasswordCubit>().submit(_password.text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<UpdatePasswordCubit, AuthFormState>(
      listener: (context, state) {
        if (state.status == AuthFormStatus.success) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.passwordUpdated)));
          context.read<AuthBloc>().add(const AuthPasswordRecoveryCompleted());
        }
      },
      builder: (context, state) => AuthLayout(
        title: l10n.choosePasswordTitle,
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  key: const Key('update.password'),
                  label: l10n.newPassword,
                  hint: l10n.validationPasswordRules,
                  controller: _password,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  prefixIcon: Icons.lock_outline,
                  validator: (v) => AuthValidators.isValidPassword(v ?? '')
                      ? null
                      : l10n.validationPasswordRules,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  key: const Key('update.confirm'),
                  label: l10n.confirmPassword,
                  controller: _confirm,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  prefixIcon: Icons.lock_outline,
                  onSubmitted: (_) => _submit(),
                  validator: (v) => v == _password.text
                      ? null
                      : l10n.validationPasswordsMatch,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (state.status == AuthFormStatus.failure && state.error != null)
            AuthErrorBanner(authErrorMessage(l10n, state.error!)),
          AppButton(
            key: const Key('update.submit'),
            label: l10n.savePassword,
            isLoading: state.isSubmitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
