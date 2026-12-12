import 'dart:async';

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
import 'package:material_ui/material_ui.dart';

/// Requests a password-reset email (T24). The confirmation never says
/// whether the address has an account. Expects a [ResetPasswordCubit].
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    unawaited(context.read<ResetPasswordCubit>().submit(_email.text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ResetPasswordCubit, AuthFormState>(
      builder: (context, state) {
        final sent = state.status == AuthFormStatus.success;
        return AuthLayout(
          title: l10n.resetPassword,
          showBack: true,
          children: [
            Text(sent ? l10n.resetLinkSent : l10n.resetPasswordIntro),
            const SizedBox(height: AppSpacing.lg),
            if (!sent) ...[
              Form(
                key: _formKey,
                child: AppTextField(
                  key: const Key('reset.email'),
                  label: l10n.email,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  prefixIcon: Icons.email_outlined,
                  onSubmitted: (_) => _submit(),
                  validator: (v) => AuthValidators.isValidEmail(v ?? '')
                      ? null
                      : l10n.validationEmail,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (state.status == AuthFormStatus.failure && state.error != null)
                AuthErrorBanner(authErrorMessage(l10n, state.error!)),
              AppButton(
                key: const Key('reset.submit'),
                label: l10n.sendResetLink,
                isLoading: state.isSubmitting,
                onPressed: _submit,
              ),
            ],
          ],
        );
      },
    );
  }
}
