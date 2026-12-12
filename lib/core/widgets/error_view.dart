import 'package:daily_expenses_tracker/core/widgets/app_button.dart';
import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';

/// Safe, user-facing error message with an optional retry action.
class ErrorView extends StatelessWidget {
  const ErrorView({
    required this.message,
    this.onRetry,
    this.retryLabel,
    super.key,
  });

  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.error_outline,
      title: message,
      action: onRetry == null
          ? null
          : AppButton(
              label: retryLabel ?? 'Retry',
              onPressed: onRetry,
              variant: AppButtonVariant.secondary,
              expand: false,
            ),
    );
  }
}
