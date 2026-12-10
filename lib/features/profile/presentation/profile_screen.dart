import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/navigation_ext.dart';
import '../../../core/config/app_config.dart';
import '../../../core/layout/content_width.dart';
import '../../../core/layout/sheet_anchor.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/application/auth_controller.dart';
import '../application/locale_controller.dart';

/// Perfil do utilizador (Fase 6) — menu da v1 modernizado.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content:
              Text(AppLocalizations.of(context).featureComingSoon)));
  }

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final current = ref.read(localeProvider).value?.languageCode;
    final choice = await showModalBottomSheet<String>(
      context: context,
      anchorPoint: anchorOf(context),

      // Navegador de topo: as metades da dobra são calculadas na janela

      // inteira (o do separador começa depois da rail).

      useRootNavigator: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          // Folha (até 640 dp): margem própria, não a da janela inteira.
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.language, style: AppTypography.title),
              const SizedBox(height: AppSpacing.md),
              for (final (code, label) in [
                (null, l10n.languageSystem),
                ('pt', l10n.languagePt),
                ('en', l10n.languageEn),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    current == code
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: current == code
                        ? AppColors.teal
                        : AppColors.grey,
                  ),
                  title: Text(label, style: AppTypography.body),
                  onTap: () => Navigator.of(context).pop(code ?? 'system'),
                ),
            ],
          ),
        ),
      ),
    );
    if (choice == null) return;
    await ref
        .read(localeProvider.notifier)
        .setLocale(choice == 'system' ? null : choice);
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      anchorPoint: anchorOf(context),
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Text(l10n.signOut, style: AppTypography.title),
        content: Text(l10n.signOutConfirm, style: AppTypography.body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style:
                TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(l10n.signOut),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await ref.read(authControllerProvider.notifier).logout();
  }

  void _showAbout(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      anchorPoint: anchorOf(context),
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Text(l10n.about, style: AppTypography.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.aboutBody, style: AppTypography.body),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.versionLabel(appVersion),
                style: AppTypography.caption),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value?.user;

    final sections = <List<(IconData, String, VoidCallback)>>[
      [
        (
          Icons.person_outline_rounded,
          l10n.myData,
          () => context.openDetail(AppRoutes.myData)
        ),
        (Icons.place_outlined, l10n.myAddresses, () => _comingSoon(context)),
        (
          Icons.lock_outline_rounded,
          l10n.changePassword,
          () => context.openDetail(AppRoutes.changePassword)
        ),
      ],
      [
        (Icons.share_rounded, l10n.shareApp, () => _comingSoon(context)),
        (
          Icons.language_rounded,
          l10n.language,
          () => _pickLanguage(context, ref)
        ),
        (Icons.thumb_up_outlined, l10n.rateApp, () => _comingSoon(context)),
        (
          Icons.lightbulb_outline_rounded,
          l10n.suggestions,
          () => _comingSoon(context)
        ),
      ],
      [
        (Icons.quiz_outlined, l10n.faq, () => _comingSoon(context)),
        (Icons.call_outlined, l10n.contactUs, () => _comingSoon(context)),
        (
          Icons.description_outlined,
          l10n.policies,
          () => _comingSoon(context)
        ),
        (Icons.info_outline_rounded, l10n.about, () => _showAbout(context)),
      ],
      [
        (
          Icons.power_settings_new_rounded,
          l10n.signOut,
          () => _confirmSignOut(context, ref)
        ),
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        // Com um formulário aberto ao lado, a seta do menu fecha o perfil
        // todo (o detalhe e o menu), não só o que estiver por cima.
        leading: BackButton(
            onPressed: () => context.closeMaster(AppRoutes.profile)),
        title: Text(l10n.profileTitle),
      ),
      body: ListView(
        padding: contentPadding(
          context,
          top: AppSpacing.screen,
          bottom: AppSpacing.screen,
        ),
        children: [
          // Cabeçalho: avatar + nome + CPF.
          Center(
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.tealSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    (user?.firstName ?? '?').substring(0, 1).toUpperCase(),
                    style: AppTypography.display
                        .copyWith(color: AppColors.tealDark),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(user?.name ?? '', style: AppTypography.headline),
                if (user != null && user.cpf.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(maskCpf(user.cpf), style: AppTypography.caption),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          for (final section in sections) ...[
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, item) in section.indexed) ...[
                    if (i > 0)
                      const Divider(
                          indent: AppSpacing.lg,
                          endIndent: AppSpacing.lg),
                    ListTile(
                      leading: Icon(item.$1,
                          color: item.$2 == l10n.signOut
                              ? AppColors.error
                              : AppColors.tealDark),
                      title: Text(item.$2,
                          style: AppTypography.body.copyWith(
                              color: item.$2 == l10n.signOut
                                  ? AppColors.error
                                  : AppColors.ink)),
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppColors.grey),
                      onTap: item.$3,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          Center(
            child: Text(l10n.versionLabel(appVersion),
                style: AppTypography.caption),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

