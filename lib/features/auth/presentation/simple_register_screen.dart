import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/privacy_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/auth_controller.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/social_login_row.dart';

/// Cadastro pelo Firebase: só o necessário (nome, e-mail e senha).
class SimpleRegisterScreen extends ConsumerStatefulWidget {
  const SimpleRegisterScreen({super.key});

  @override
  ConsumerState<SimpleRegisterScreen> createState() =>
      _SimpleRegisterScreenState();
}

class _SimpleRegisterScreenState extends ConsumerState<SimpleRegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    ref.read(authControllerProvider.notifier).register(RegisterData(
          name: _name.text.trim(),
          email: _email.text.trim().toLowerCase(),
          password: _password.text,
          phone: '',
          cpf: '',
          birthDate: '',
          state: '',
          city: '',
          gender: null,
        ));
  }

  void _showPrivacy() => showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Política de privacidade'),
          content: const SingleChildScrollView(child: Text(privacyText)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: const Text('Fechar'),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loading = ref.watch(authControllerProvider).isLoading;
    ref.listen(authControllerProvider, (_, next) {
      if (!next.hasError || next.isLoading) return;
      final error = next.error;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              error is ApiException ? error.message : l10n.genericError)));
    });
    return AuthScaffold(
      title: l10n.registerTitle,
      showBack: true,
      children: [
        const SocialLoginRow(),
        const SizedBox(height: AppSpacing.xl),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _name,
                hint: l10n.fullNameHint,
                icon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? l10n.requiredField
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _email,
                hint: l10n.emailHint,
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    isValidEmail(v ?? '') ? null : l10n.invalidEmail,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _password,
                hint: l10n.createPasswordHint,
                icon: Icons.lock_outline_rounded,
                obscureText: true,
                validator: (v) =>
                    (v ?? '').length >= 8 ? null : 'Use ao menos 8 caracteres.',
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: _showPrivacy,
                child: const Text(
                    'Ao criar a conta, você concorda com a Política de privacidade'),
              ),
              AppButton(
                label: l10n.registerTitle,
                loading: loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
