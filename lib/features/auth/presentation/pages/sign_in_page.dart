import 'dart:async';

import 'package:daily_expenses_tracker/app/router/app_routes.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/widgets/app_button.dart';
import 'package:daily_expenses_tracker/core/widgets/app_text_field.dart';
import 'package:daily_expenses_tracker/features/auth/domain/auth_validators.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/cubit/auth_form_cubits.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/widgets/auth_error_text.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/widgets/auth_layout.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Email/password sign-in (T23). Expects a [SignInCubit] above it.
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    unawaited(
      context.read<SignInCubit>().submit(
        email: _email.text,
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<SignInCubit, AuthFormState>(
      builder: (context, state) {
        return AuthLayout(
          title: l10n.appTitle,
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    key: const Key('signIn.email'),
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
                    key: const Key('signIn.password'),
                    label: l10n.password,
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    prefixIcon: Icons.lock_outline,
                    onSubmitted: (_) => _submit(),
                    validator: (v) => (v == null || v.isEmpty)
                        ? l10n.validationPasswordRequired
                        : null,
                  ),
                ],
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => context.pushNamed(AppRouteNames.resetPassword),
                child: Text(l10n.forgotPassword),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (state.status == AuthFormStatus.failure && state.error != null)
              AuthErrorBanner(authErrorMessage(l10n, state.error!)),
            AppButton(
              key: const Key('signIn.submit'),
              label: l10n.signIn,
              isLoading: state.isSubmitting,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: l10n.noAccountPrompt,
              variant: AppButtonVariant.text,
              onPressed: () => context.goNamed(AppRouteNames.signUp),
            ),
          ],
        );
      },
    );
  }
}
