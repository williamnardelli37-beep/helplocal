import 'package:brasil_fields/brasil_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/field_pair.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/auth_controller.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/social_login_row.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _cpf = TextEditingController();
  final _birthDate = TextEditingController();
  final _city = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _state;
  Gender? _gender;
  bool _obscure = true;

  /// Erros 422 por campo (nomes do contrato) — mostrados no próprio campo
  /// e limpos assim que o utilizador o edita.
  Map<String, String> _serverErrors = const {};

  static const _ufs = [
    'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS',
    'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC',
    'SP', 'SE', 'TO',
  ];

  @override
  void dispose() {
    for (final c in [
      _name, _email, _cpf, _birthDate, _city, _phone, _password, _confirm,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    _serverErrors = const {};
    if (!_formKey.currentState!.validate()) return;
    ref.read(authControllerProvider.notifier).register(RegisterData(
          name: _name.text.trim(),
          email: _email.text.trim().toLowerCase(),
          phone: toCanonicalPhone(_phone.text),
          cpf: digitsOnly(_cpf.text),
          birthDate: brDateToIso(_birthDate.text),
          state: _state!,
          city: _city.text.trim(),
          gender: _gender,
          password: _password.text,
        ));
  }

  void _showServerErrors(ApiException e) {
    setState(() {
      _serverErrors = {
        for (final entry in e.fieldErrors.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value.first,
      };
    });
    _formKey.currentState!.validate();
  }

  /// Validador que dá prioridade ao erro do servidor para esse campo.
  String? Function(String?) _withServer(
          String field, String? Function(String?) local) =>
      (v) => _serverErrors[field] ?? local(v);

  ValueChanged<String> _clearServer(String field) => (_) {
        if (_serverErrors.containsKey(field)) {
          setState(() => _serverErrors = {..._serverErrors}..remove(field));
        }
      };

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty)
          ? AppLocalizations.of(context).requiredField
          : null;

  InputDecoration _dropdownDecoration(IconData icon, String hint) =>
      InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.grey, size: 22),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);

    ref.listen(authControllerProvider, (_, next) {
      if (!next.hasError || next.isLoading) return;
      final error = next.error;
      if (error is ApiException && error.isValidation) {
        _showServerErrors(error);
        return;
      }
      final message = error is ApiException ? error.message : l10n.genericError;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    });

    return AuthScaffold(
      title: l10n.registerTitle,
      subtitle: l10n.registerSubtitle,
      showBack: true,
      children: [
        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                controller: _name,
                hint: l10n.fullNameHint,
                icon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                validator: _withServer('name', _required),
                onChanged: _clearServer('name'),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _email,
                hint: l10n.emailHint,
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: _withServer('email', (v) {
                  if (v == null || v.trim().isEmpty) return l10n.requiredField;
                  if (!isValidEmail(v)) return l10n.invalidEmail;
                  return null;
                }),
                onChanged: _clearServer('email'),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _cpf,
                hint: l10n.cpfHint,
                icon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  CpfInputFormatter(),
                ],
                validator: _withServer('cpf', (v) {
                  if (v == null || v.isEmpty) return l10n.requiredField;
                  if (!UtilBrasilFields.isCPFValido(v)) return l10n.invalidCpf;
                  return null;
                }),
                onChanged: _clearServer('cpf'),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _birthDate,
                hint: l10n.birthDateHint,
                icon: Icons.calendar_today_outlined,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  DataInputFormatter(),
                ],
                validator: _withServer('birth_date', (v) {
                  if (v == null || v.isEmpty) return l10n.requiredField;
                  if (v.length != 10) return l10n.invalidBirthDate;
                  return null;
                }),
                onChanged: _clearServer('birth_date'),
              ),
              const SizedBox(height: AppSpacing.md),
              FieldPair(
                first: DropdownButtonFormField<String>(
                  initialValue: _state,
                  isExpanded: true,
                  decoration: _dropdownDecoration(
                      Icons.map_outlined, l10n.stateHint),
                  style: AppTypography.body
                      .copyWith(color: AppColors.ink),
                  items: [
                    for (final uf in _ufs)
                      DropdownMenuItem(value: uf, child: Text(uf)),
                  ],
                  onChanged: (v) => setState(() => _state = v),
                  validator: (v) =>
                      _serverErrors['state'] ??
                      (v == null ? l10n.requiredField : null),
                ),
                second: AppTextField(
                  controller: _city,
                  hint: l10n.cityHint,
                  icon: Icons.location_city_rounded,
                  textInputAction: TextInputAction.next,
                  validator: _withServer('city', _required),
                  onChanged: _clearServer('city'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _phone,
                hint: l10n.whatsappHint,
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  TelefoneInputFormatter(),
                ],
                validator: _withServer('phone', (v) {
                  if (v == null || v.isEmpty) return l10n.requiredField;
                  if (v.length < 14) return l10n.invalidPhone;
                  return null;
                }),
                onChanged: _clearServer('phone'),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<Gender>(
                initialValue: _gender,
                isExpanded: true,
                decoration: _dropdownDecoration(
                    Icons.diversity_3_outlined, l10n.genderHint),
                style: AppTypography.body.copyWith(color: AppColors.ink),
                items: [
                  for (final g in Gender.values)
                    DropdownMenuItem(value: g, child: Text(g.label(l10n))),
                ],
                onChanged: (v) => setState(() => _gender = v),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _password,
                hint: l10n.createPasswordHint,
                icon: Icons.lock_outline_rounded,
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
                validator: _withServer('password', (v) {
                  if (v == null || v.isEmpty) return l10n.requiredField;
                  if (v.length < 8) return l10n.passwordTooShort;
                  return null;
                }),
                onChanged: _clearServer('password'),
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
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        AppButton(
          label: l10n.registerButton,
          loading: auth.isLoading,
          onPressed: _submit,
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: TextButton(
            onPressed: () => context.pop(),
            child: Text(l10n.alreadyHaveAccount),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const SocialLoginRow(),
      ],
    );
  }
}
