import 'dart:async';

import 'package:daily_expenses_tracker/app/router/app_routes.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/widgets/app_button.dart';
import 'package:daily_expenses_tracker/core/widgets/app_text_field.dart';
import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:daily_expenses_tracker/features/auth/domain/auth_validators.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/cubit/auth_form_cubits.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/widgets/auth_error_text.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/widgets/auth_layout.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Email/password registration (T22). The profile and default wallet are
/// created by the database trigger. Expects a [SignUpCubit] above it.
class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    unawaited(
      context.read<SignUpCubit>().submit(
        email: _email.text,
        password: _password.text,
        language: Localizations.localeOf(context).languageCode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<SignUpCubit, AuthFormState>(
      builder: (context, state) {
        if (state.status == AuthFormStatus.success &&
            state.needsEmailConfirmation) {
          return Scaffold(
            body: SafeArea(
              child: EmptyState(
                icon: Icons.mark_email_read_outlined,
                title: l10n.checkEmailTitle,
                message: l10n.checkEmailMessage,
                action: AppButton(
                  label: l10n.backToSignIn,
                  expand: false,
                  onPressed: () => context.goNamed(AppRouteNames.signIn),
                ),
              ),
            ),
          );
        }
        return AuthLayout(
          title: l10n.signUp,
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    key: const Key('signUp.email'),
                    label: l10n.email,
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    prefixIcon: Icons.email_outlined,
                    validator: (v) => AuthValidators.isValidEmail(v ?? '')
                        ? null
                        : l10n.validationEmail,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    key: const Key('signUp.password'),
                    label: l10n.password,
                    hint: l10n.validationPasswordRules,
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    prefixIcon: Icons.lock_outline,
                    validator: (v) => AuthValidators.isValidPassword(v ?? '')
                        ? null
                        : l10n.validationPasswordRules,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    key: const Key('signUp.confirm'),
                    label: l10n.confirmPassword,
                    controller: _confirm,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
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
              key: const Key('signUp.submit'),
              label: l10n.signUp,
              isLoading: state.isSubmitting,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: l10n.haveAccountPrompt,
              variant: AppButtonVariant.text,
              onPressed: () => context.goNamed(AppRouteNames.signIn),
            ),
          ],
        );
      },
    );
  }
}
