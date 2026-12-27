import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/navigation_ext.dart';
import '../../../core/config/app_config.dart';
import '../../../core/config/privacy_text.dart';
import '../../../core/layout/content_width.dart';
import '../../../core/layout/sheet_anchor.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/google_auth.dart';
import '../application/locale_controller.dart';

/// Perfil do utilizador (Fase 6) — menu da v1 modernizado.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _info(BuildContext context, String title, String text) {
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(text)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  Future<void> _resetPassword(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Sua conta entra pelo Google; a senha é a do Google.';
    if (GoogleAuth.usesPassword) {
      final email = GoogleAuth.currentUser!.email!;
      try {
        await GoogleAuth.resetPassword(email);
        message = 'Enviamos o link para trocar a senha para $email.';
      } catch (_) {
        message = 'Não foi possível enviar o e-mail agora.';
      }
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(authControllerProvider.notifier);
    var password = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Excluir minha conta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('A conta e as notas salvas serão apagadas. '
                'Não dá para desfazer.'),
            if (GoogleAuth.usesPassword)
              TextField(
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Sua senha'),
                onChanged: (value) => password = value,
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await controller.deleteAccount(password: password);
      messenger.showSnackBar(const SnackBar(content: Text('Conta excluída.')));
    } catch (error) {
      debugPrint('Exclusão falhou: $error');
      messenger.showSnackBar(const SnackBar(
          content: Text('Não foi possível excluir. Confira a senha e a internet.')));
    }
  }

  Future<void> _share(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(const ClipboardData(
        text: 'Conheça o HelpLocal: compare preços e economize nas compras.'));
    messenger.showSnackBar(const SnackBar(content: Text('Convite copiado.')));
  }

  Future<void> _email(BuildContext context, String subject) async {
    const email = String.fromEnvironment('SUPPORT_EMAIL');
    if (email.isEmpty) {
      return _info(context, subject, 'O e-mail de atendimento ainda não foi configurado.');
    }
    await launchUrl(Uri(
        scheme: 'mailto',
        path: email,
        query: 'subject=${Uri.encodeComponent('HelpLocal: $subject')}'));
  }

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
      backgroundColor: Colors.transparent,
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
        (Icons.place_outlined, l10n.myAddresses,
          () => context.openDetail(AppRoutes.myData)),
        (
          Icons.lock_outline_rounded,
          l10n.changePassword,
          () => GoogleAuth.currentUser != null
              ? _resetPassword(context)
              : context.openDetail(AppRoutes.changePassword)
        ),
      ],
      [
        (Icons.share_rounded, l10n.shareApp, () => _share(context)),
        (
          Icons.language_rounded,
          l10n.language,
          () => _pickLanguage(context, ref)
        ),
        (Icons.thumb_up_outlined, l10n.rateApp, () => _comingSoon(context)),
        (
          Icons.lightbulb_outline_rounded,
          l10n.suggestions,
          () => _email(context, 'Sugestão')
        ),
      ],
      [
        (Icons.quiz_outlined, l10n.faq, () => _info(context, 'Perguntas e respostas',
            'Os preços são exatos?\nSão dos catálogos online ou de demonstração. Confirme na loja.\n\n'
            'Como comparar mercados?\nAdicione produtos ao carrinho e toque em Avaliar mercados.\n\n'
            'Como chegar ao mercado?\nDepois da avaliação, toque em Direcionar.')),
        (Icons.call_outlined, l10n.contactUs, () => _email(context, 'Contato')),
        (
          Icons.description_outlined,
          l10n.policies,
          () => _info(context, 'Política de privacidade', privacyText)
        ),
        (Icons.info_outline_rounded, l10n.about, () => _showAbout(context)),
      ],
      [
        if (GoogleAuth.currentUser != null)
          (
            Icons.delete_forever_outlined,
            'Excluir minha conta',
            () => _deleteAccount(context, ref)
          ),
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

