import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../layout/content_width.dart';
import '../network/api_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Aviso na home enquanto o email não está confirmado (decisão D1: a
/// verificação não bloqueia o registo, mas as escritas vão exigi-la).
/// Preparado para o `403 code=email_unverified` das fases seguintes.
class EmailUnverifiedBanner extends ConsumerStatefulWidget {
  const EmailUnverifiedBanner({super.key});

  @override
  ConsumerState<EmailUnverifiedBanner> createState() =>
      _EmailUnverifiedBannerState();
}

class _EmailUnverifiedBannerState extends ConsumerState<EmailUnverifiedBanner> {
  bool _sending = false;

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _sending = true);
    try {
      await ref.read(authRepositoryProvider).resendVerificationEmail();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.emailVerificationSent)));
      // Pode já ter confirmado noutro dispositivo.
      await ref.read(authControllerProvider.notifier).refreshUser();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content:
                Text(e is ApiException ? e.message : l10n.genericError)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value?.user;
    if (user == null || user.emailVerified) return const SizedBox.shrink();

    return Container(
      margin: contentPadding(context),
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          const Icon(Icons.mark_email_unread_outlined,
              color: AppColors.inkSoft, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(l10n.emailUnverifiedBanner,
                style: AppTypography.caption
                    .copyWith(color: AppColors.inkSoft)),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton(
            onPressed: _sending ? null : _resend,
            child: Text(l10n.emailUnverifiedResend),
          ),
        ],
      ),
    );
  }
}
