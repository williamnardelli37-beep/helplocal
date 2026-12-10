import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/auth_repository.dart';
import 'otp_screen.dart';
import 'widgets/auth_scaffold.dart';

/// Recuperar acesso: email, telefone **ou** CPF (decisão D2 do contrato).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  /// Email em minúsculas; telefone e CPF só dígitos (o backend distingue
  /// pelo tamanho: 11 dígitos = CPF, 12–13 = telefone com DDI).
  static String canonical(String input) {
    final v = input.trim();
    if (v.contains('@')) return v.toLowerCase();
    final d = digitsOnly(v);
    return d.length == 10 ? '55$d' : d;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final identifier = canonical(_identifier.text);
      final challenge = await ref
          .read(authRepositoryProvider)
          .forgotPassword(identifier: identifier);
      if (!mounted) return;
      context.push(
        AppRoutes.otp,
        extra: OtpArgs(
          challengeId: challenge.challengeId,
          identifier: identifier,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final message = e is ApiException ? e.message : l10n.genericError;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthScaffold(
      title: l10n.recoverTitle,
      subtitle: l10n.recoverSubtitle,
      showBack: true,
      children: [
        Form(
          key: _formKey,
          child: AppTextField(
            controller: _identifier,
            hint: l10n.registeredEmailHint,
            icon: Icons.alternate_email_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        AppButton(
          label: l10n.recoverButton,
          loading: _loading,
          onPressed: _submit,
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: TextButton(
            onPressed: () => context.pop(),
            child: Text(l10n.backToLogin),
          ),
        ),
      ],
    );
  }
}
