import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../network/api_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_button.dart';

/// Estado de erro de rede com "Tentar novamente" (`ref.invalidate`).
class AsyncErrorView extends StatelessWidget {
  const AsyncErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final message = switch (error) {
      ApiException(:final message) => message,
      NetworkException() => l10n.loadError,
      _ => l10n.genericError,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.grey),
            const SizedBox(height: AppSpacing.lg),
            Text(message, style: AppTypography.body, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: l10n.retry,
              variant: AppButtonVariant.tonal,
              expanded: false,
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// Snackbar para o `403 email_unverified` das escritas, com acção de
/// reenviar o email de confirmação.
void showEmailUnverifiedSnackBar(BuildContext context,
    {required VoidCallback onResend}) {
  final l10n = AppLocalizations.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(l10n.emailUnverifiedWrite),
      action: SnackBarAction(label: l10n.emailUnverifiedAction, onPressed: onResend),
    ));
}

/// Mensagem de erro de uma escrita: `email_unverified` tem tratamento
/// próprio; o resto mostra a mensagem da API ou o erro genérico.
void showWriteError(BuildContext context, Object error,
    {required VoidCallback onResendEmail}) {
  if (error is ApiException && error.code == 'email_unverified') {
    showEmailUnverifiedSnackBar(context, onResend: onResendEmail);
    return;
  }
  final l10n = AppLocalizations.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
        content: Text(error is ApiException ? error.message : l10n.genericError)));
}
