import 'package:brasil_fields/brasil_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/auth_controller.dart';
import '../data/auth_repository.dart';
import '../data/google_auth.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/social_login_row.dart';

/// Aplica a máscara de telefone só quando o texto começa por dígito;
/// emails passam intactos.
class LoginIdentifierFormatter extends TextInputFormatter {
  final _phone = TelefoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text;
    if (text.isEmpty || !RegExp(r'^\d').hasMatch(text)) return newValue;
    // Só dígitos para a máscara; permite colar "(54) 99911-0001".
    final digits = digitsOnly(text);
    if (digits.length > 11) return oldValue;
    final plain = newValue.copyWith(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
    return _phone.formatEditUpdate(
        oldValue.copyWith(text: digitsOnly(oldValue.text)), plain);
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ref.read(authControllerProvider.notifier).login(
          identifier: canonicalIdentifier(_identifier.text),
          password: _password.text,
        );
  }

  Future<void> _forgot() async {
    if (!GoogleAuth.ready) {
      context.push(AppRoutes.forgotPassword);
      return;
    }
    final email = _identifier.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Digite seu e-mail no campo acima e toque de novo.';
    if (email.contains('@')) {
      try {
        await GoogleAuth.resetPassword(email);
        message = 'Se houver conta, enviamos o link para $email.';
      } catch (_) {
        message = 'Não foi possível enviar o e-mail agora.';
      }
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);

    ref.listen(authControllerProvider, (_, next) {
      if (next.hasError && !next.isLoading) {
        final error = next.error;
        final message = switch (error) {
          InvalidCredentialsException() => l10n.invalidCredentials,
          ApiException(:final message) => message,
          _ => l10n.genericError,
        };
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    });

    return AuthScaffold(
      title: l10n.loginTitle,
      subtitle: l10n.loginSubtitle,
      children: [
        const SocialLoginRow(),
        const SizedBox(height: AppSpacing.xl),
        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                controller: _identifier,
                hint: l10n.loginIdentifierHint,
                icon: Icons.alternate_email_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                inputFormatters: [LoginIdentifierFormatter()],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return l10n.requiredField;
                  if (!isValidLoginIdentifier(v)) return l10n.invalidIdentifier;
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _password,
                hint: l10n.passwordHint,
                icon: Icons.lock_outline_rounded,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                suffix: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.grey,
                    size: 22,
                  ),
                ),
                validator: (v) =>
                    (v == null || v.isEmpty) ? l10n.requiredField : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        AppButton(
          label: l10n.enter,
          loading: auth.isLoading,
          onPressed: _submit,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: TextButton(
                onPressed: _forgot,
                child: Text(l10n.forgotPassword,
                    overflow: TextOverflow.ellipsis),
              ),
            ),
            Flexible(
              child: TextButton(
                onPressed: () => context.push(AppRoutes.register),
                child: Text(l10n.createAccount,
                    overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
