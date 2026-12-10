import 'package:brasil_fields/brasil_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/layout/content_width.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/field_pair.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/auth_repository.dart';
import '../../map/application/gps_service.dart';

/// Meus dados (Fase 1): edição do perfil. CPF e email são só-leitura;
/// os restantes campos vão para `PATCH /auth/me`.
class MyDataScreen extends ConsumerStatefulWidget {
  const MyDataScreen({super.key});

  @override
  ConsumerState<MyDataScreen> createState() => _MyDataScreenState();
}

class _MyDataScreenState extends ConsumerState<MyDataScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _birthDate = TextEditingController();
  final _city = TextEditingController();
  final _phone = TextEditingController();
  final _street = TextEditingController();
  final _number = TextEditingController();
  final _district = TextEditingController();
  final _cep = TextEditingController();
  String? _state;
  Gender? _gender;
  double? _lat;
  double? _lng;

  /// Coordenadas recapturadas nesta edição (deixam de ser as da morada
  /// antiga).
  bool _locationRecaptured = false;
  bool _saving = false;
  bool _gettingLocation = false;
  bool _seeded = false;

  Map<String, String> _serverErrors = const {};

  /// Chaves de erro 422 que têm um campo no formulário para as mostrar.
  /// Tudo o que vier fora daqui (número, bairro, lat/lng, campos proibidos
  /// como `email`/`cpf`/`role`) aparece num snackbar — nunca é engolido.
  static const _boundKeys = {
    'name',
    'phone',
    'birth_date',
    'gender',
    'address.street',
    'address.city',
    'address.state',
    'address.cep',
  };

  /// `95020450` → `95020-450` para exibição.
  static String _maskCep(String? cep) {
    final d = digitsOnly(cep ?? '');
    return d.length == 8 ? '${d.substring(0, 5)}-${d.substring(5)}' : (cep ?? '');
  }

  static const _ufs = [
    'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS',
    'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC',
    'SP', 'SE', 'TO',
  ];

  @override
  void dispose() {
    for (final c in [
      _name, _birthDate, _city, _phone, _street, _number, _district, _cep,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Preenche os campos a partir do utilizador em sessão (uma vez).
  void _seed(User user) {
    if (_seeded) return;
    _seeded = true;
    _name.text = user.name;
    _birthDate.text = isoToBrDate(user.birthDate);
    _phone.text = formatBrPhone(user.phone);
    _city.text = user.address.city ?? '';
    _street.text = user.address.street ?? '';
    _number.text = user.address.number ?? '';
    _district.text = user.address.district ?? '';
    _cep.text = _maskCep(user.address.cep);
    _state = user.address.state;
    _gender = user.gender;
    _lat = user.address.lat;
    _lng = user.address.lng;
  }

  /// A morada escrita já não é a do perfil, mas as coordenadas ainda são
  /// as antigas: a home continuaria a ordenar pela morada anterior.
  bool _locationIsStale(Address saved) {
    if (_lat == null || _lng == null || _locationRecaptured) return false;
    String norm(String? v) => (v ?? '').trim();
    return norm(_street.text) != norm(saved.street) ||
        norm(_number.text) != norm(saved.number) ||
        norm(_district.text) != norm(saved.district) ||
        norm(_city.text) != norm(saved.city) ||
        digitsOnly(_cep.text) != digitsOnly(saved.cep ?? '') ||
        norm(_state) != norm(saved.state);
  }

  ValueChanged<String> _clearServer(String field) => (_) {
        if (_serverErrors.containsKey(field)) {
          setState(() => _serverErrors = {..._serverErrors}..remove(field));
        }
      };

  String? Function(String?) _withServer(
          String field, String? Function(String?) local) =>
      (v) => _serverErrors[field] ?? local(v);

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty)
          ? AppLocalizations.of(context).requiredField
          : null;

  Future<void> _useCurrentLocation() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _gettingLocation = true);
    try {
      final gps = ref.read(gpsServiceProvider);
      if (!await gps.requestAccess()) throw const _LocationDenied();
      final pos = await gps.current();
      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _locationRecaptured = true;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.locationCaptured)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.locationUnavailable)));
    } finally {
      if (mounted) setState(() => _gettingLocation = false);
    }
  }

  /// Escolher no mapa: o pino parte da localização guardada (ou da actual
  /// desta edição).
  Future<void> _pickOnMap() async {
    final l10n = AppLocalizations.of(context);
    final initial =
        _lat != null && _lng != null ? LatLng(_lat!, _lng!) : null;
    final picked =
        await context.push<LatLng>(AppRoutes.pickLocation, extra: initial);
    if (picked == null || !mounted) return;
    setState(() {
      _lat = picked.latitude;
      _lng = picked.longitude;
      _locationRecaptured = true;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.locationCaptured)));
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    _serverErrors = const {};
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(authControllerProvider.notifier).updateProfile(
            ProfileUpdate(
              name: _name.text.trim(),
              phone: toCanonicalPhone(_phone.text),
              birthDate: brDateToIso(_birthDate.text),
              gender: _gender,
              street: _street.text.trim().isEmpty ? null : _street.text.trim(),
              number: _number.text.trim().isEmpty ? null : _number.text.trim(),
              district:
                  _district.text.trim().isEmpty ? null : _district.text.trim(),
              city: _city.text.trim(),
              state: _state!,
              // Contrato: 8 dígitos, sem hífen.
              cep: digitsOnly(_cep.text).isEmpty ? null : digitsOnly(_cep.text),
              lat: _lat,
              lng: _lng,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.profileSaved)));
      // Aberto por link directo não há para onde voltar: vai ao menu.
      context.canPop() ? context.pop() : context.go(AppRoutes.profile);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isValidation) {
        final errors = {
          for (final entry in e.fieldErrors.entries)
            if (entry.value.isNotEmpty) entry.key: entry.value.first,
        };
        setState(() => _serverErrors = errors);
        _formKey.currentState!.validate();
        // Erro sem campo ligado (ou 422 sem `errors`): avisa sempre.
        final unbound = errors.keys.where((k) => !_boundKeys.contains(k));
        if (unbound.isNotEmpty || errors.isEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(e.message)));
        }
      } else {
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

  InputDecoration _dropdownDecoration(IconData icon, String hint) =>
      InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.grey, size: 22),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value?.user;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(leading: const BackButton(), title: Text(l10n.myData)),
        body: Center(child: Text(l10n.genericError, style: AppTypography.body)),
      );
    }
    _seed(user);
    final hasLocation = _lat != null && _lng != null;

    return Scaffold(
      appBar: AppBar(leading: const BackButton(), title: Text(l10n.editData)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: contentPadding(
            context,
            top: AppSpacing.screen,
            bottom: AppSpacing.screen,
          ),
          children: [
            // Só-leitura: email e CPF são a identidade da conta.
            _ReadOnlyField(label: l10n.fieldEmail, value: user.email),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md),
              child: Text(l10n.emailNotEditable,
                  style: AppTypography.caption
                      .copyWith(color: AppColors.grey)),
            ),
            const SizedBox(height: AppSpacing.md),
            _ReadOnlyField(label: l10n.cpfHint, value: maskCpf(user.cpf)),
            const SizedBox(height: AppSpacing.lg),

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
              validator: (_) => _serverErrors['gender'],
              onChanged: (v) => setState(() {
                _gender = v;
                _serverErrors = {..._serverErrors}..remove('gender');
              }),
            ),
            const SizedBox(height: AppSpacing.xl),

            Text(l10n.fieldLocation.toUpperCase(),
                style: AppTypography.label
                    .copyWith(color: AppColors.grey, letterSpacing: 1)),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _street,
              hint: l10n.fieldStreet,
              icon: Icons.signpost_outlined,
              textInputAction: TextInputAction.next,
              validator: _withServer('address.street', (_) => null),
              onChanged: _clearServer('address.street'),
            ),
            const SizedBox(height: AppSpacing.md),
            FieldPair(
              firstFlex: 2,
              secondFlex: 3,
              first: AppTextField(
                controller: _number,
                hint: l10n.fieldNumber,
                icon: Icons.tag_rounded,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
              ),
              second: AppTextField(
                controller: _district,
                hint: l10n.fieldDistrict,
                icon: Icons.holiday_village_outlined,
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FieldPair(
              first: DropdownButtonFormField<String>(
                initialValue: _state,
                isExpanded: true,
                decoration:
                    _dropdownDecoration(Icons.map_outlined, l10n.stateHint),
                style: AppTypography.body.copyWith(color: AppColors.ink),
                items: [
                  for (final uf in _ufs)
                    DropdownMenuItem(value: uf, child: Text(uf)),
                ],
                onChanged: (v) => setState(() => _state = v),
                validator: (v) =>
                    _serverErrors['address.state'] ??
                    (v == null ? l10n.requiredField : null),
              ),
              second: AppTextField(
                controller: _city,
                hint: l10n.cityHint,
                icon: Icons.location_city_rounded,
                textInputAction: TextInputAction.next,
                validator: _withServer('address.city', _required),
                onChanged: _clearServer('address.city'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _cep,
              hint: l10n.fieldCep,
              icon: Icons.markunread_mailbox_outlined,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                CepInputFormatter(),
              ],
              validator: _withServer('address.cep', (v) {
                final d = digitsOnly(v ?? '');
                return d.isEmpty || d.length == 8 ? null : l10n.invalidCep;
              }),
              onChanged: _clearServer('address.cep'),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _gettingLocation ? null : _useCurrentLocation,
              icon: _gettingLocation
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      hasLocation
                          ? Icons.gps_fixed_rounded
                          : Icons.my_location_rounded,
                      color: hasLocation ? AppColors.priceBest : null,
                    ),
              // A acção está sempre disponível (também para actualizar);
              // o ícone verde indica que já há uma localização definida.
              label: Text(l10n.useCurrentLocation),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: _gettingLocation ? null : _pickOnMap,
              icon: const Icon(Icons.map_outlined),
              label: Text(l10n.pickOnMap),
            ),
            // Reage à escrita nos campos da morada sem reconstruir o ecrã.
            ListenableBuilder(
              listenable:
                  Listenable.merge([_street, _number, _district, _city, _cep]),
              builder: (context, _) => _locationIsStale(user.address)
                  ? Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(right: AppSpacing.sm),
                            child: Icon(Icons.info_outline_rounded,
                                size: 18, color: AppColors.warningDark),
                          ),
                          Expanded(
                            child: Text(l10n.locationStale,
                                style: AppTypography.caption
                                    .copyWith(color: AppColors.inkSoft)),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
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

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption),
          const SizedBox(height: 2),
          Text(value, style: AppTypography.bodyStrong),
        ],
      ),
    );
  }
}

class _LocationDenied implements Exception {
  const _LocationDenied();
}
