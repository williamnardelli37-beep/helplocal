import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Build sem `API_BASE_URL` (E4): a app não arranca em mock.
class MissingApiConfigScreen extends StatelessWidget {
  const MissingApiConfigScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.settings_suggest_outlined,
                  size: 56, color: AppColors.grey),
              const SizedBox(height: AppSpacing.xl),
              Text(l10n.missingApiConfigTitle, style: AppTypography.headline),
              const SizedBox(height: AppSpacing.md),
              Text(l10n.missingApiConfigBody,
                  style: AppTypography.body, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
