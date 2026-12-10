import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/layout/content_width.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/auth_repository.dart';

/// Alterar senha (Fase 1): `PUT /auth/password`. A sessão actual mantém-se;
/// as outras são revogadas pelo backend.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  String? _currentError;
  String? _passwordError;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _currentError = null;
      _passwordError = null;
    });
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(authControllerProvider.notifier).changePassword(
            currentPassword: _current.text,
            password: _password.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.passwordChangedOk)));
      // Aberto por link directo não há para onde voltar: vai ao menu.
      context.canPop() ? context.pop() : context.go(AppRoutes.profile);
    } on WrongPasswordException {
      if (!mounted) return;
      setState(() => _currentError = l10n.wrongCurrentPassword);
      _formKey.currentState!.validate();
    } on ApiException catch (e) {
      if (!mounted) return;
      // `errors.password` (política, igual à actual…) → campo "Nova senha".
      final passwordError = e.fieldError('password');
      if (e.isValidation && passwordError != null) {
        setState(() => _passwordError = passwordError);
        _formKey.currentState!.validate();
      } else {
        // 429, 403 ou 422 noutra chave: a mensagem do servidor.
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      }
    } on NetworkException {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.connectionError)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.genericError)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(l10n.changePasswordTitle),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: contentPadding(
            context,
            top: AppSpacing.screen,
            bottom: AppSpacing.screen,
          ),
          children: [
            AppTextField(
              controller: _current,
              hint: l10n.currentPasswordHint,
              icon: Icons.lock_outline_rounded,
              obscureText: true,
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  _currentError ??
                  ((v == null || v.isEmpty) ? l10n.requiredField : null),
              onChanged: (_) {
                if (_currentError != null) {
                  setState(() => _currentError = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _password,
              hint: l10n.newPasswordFieldHint,
              icon: Icons.lock_reset_rounded,
              obscureText: _obscure,
              textInputAction: TextInputAction.next,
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
              validator: (v) {
                if (_passwordError != null) return _passwordError;
                if (v == null || v.isEmpty) return l10n.requiredField;
                if (v.length < 8) return l10n.passwordTooShort;
                return null;
              },
              onChanged: (_) {
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _confirm,
              hint: l10n.confirmPasswordHint,
              icon: Icons.lock_outline_rounded,
              obscureText: true,
              textInputAction: TextInputAction.done,
              validator: (v) =>
                  v != _password.text ? l10n.passwordsDontMatch : null,
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: l10n.saveChanges,
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
