import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/mock/mock_db.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/token_storage.dart';
import '../../../core/utils/format.dart';
import 'auth_repository.dart';
import 'google_auth.dart';

/// Mock com latência simulada, validado contra `assets/mock/db.json`.
/// Login por email ou telefone; OTP aceita `123456`.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._ref);

  final Ref _ref;
  static const _delay = Duration(milliseconds: 800);
  static const otpCode = '123456';
  static const _accountsKey = 'helplocal.demo.accounts.v1';

  Future<List<Map<String, dynamic>>> _savedAccounts() async {
    final raw = (await SharedPreferences.getInstance()).getString(_accountsKey);
    if (raw == null) return [];
    try { return (jsonDecode(raw) as List).cast<Map<String, dynamic>>(); } catch (_) { return []; }
  }

  Future<void> _saveAccounts(List<Map<String, dynamic>> accounts) async {
    await (await SharedPreferences.getInstance()).setString(_accountsKey, jsonEncode(accounts));
  }

  MockDb get _db => _ref.read(mockDbProvider);

  static String _local(String phone) {
    final d = digitsOnly(phone);
    return d.startsWith('55') && d.length >= 12 ? d.substring(2) : d;
  }

  static int _idOf(MockUser u) => int.parse(digitsOnly(u.id));

  static User toUser(MockUser u) => User(
        id: _idOf(u),
        name: u.name,
        email: u.email,
        emailVerifiedAt: DateTime(2026, 7, 1),
        phone: toCanonicalPhone(u.whatsapp),
        cpf: u.cpf,
        birthDate: u.birthDate,
        gender: switch (u.gender) {
          'Feminino' => Gender.female,
          'Masculino' => Gender.male,
          'Outro' => Gender.other,
          _ => Gender.unspecified,
        },
        address: Address(
          street: u.address.street,
          number: u.address.number,
          district: u.address.district,
          city: u.address.city,
          state: u.address.state,
          cep: u.address.cep,
          lat: u.address.location.latitude,
          lng: u.address.location.longitude,
        ),
      );

  static AuthTokens _tokens(int userId) {
    final now = DateTime.now();
    return AuthTokens(
      accessToken: 'mock-access-$userId',
      accessExpiresAt: now.add(const Duration(hours: 1)),
      refreshToken: 'mock-refresh-$userId-${now.millisecondsSinceEpoch}',
      refreshExpiresAt: now.add(const Duration(days: 30)),
    );
  }

  @override
  Future<AuthSession> login(
      {required String identifier, required String password}) async {
    await Future<void>.delayed(_delay);
    final db = _db;
    final id = identifier.trim().toLowerCase();
    final saved = await _savedAccounts();
    for (final account in saved) {
      final user = User.fromJson(Map<String, dynamic>.from(account['user'] as Map));
      final match = id.contains('@') ? user.email.toLowerCase() == id : _local(user.phone) == _local(id);
      if (match) {
        if ((account['password'] as String?) != password) throw InvalidCredentialsException();
        return AuthSession(tokens: _tokens(user.id), user: user);
      }
    }
    MockUser? found;
    for (final u in db.users) {
      final match = id.contains('@')
          ? u.email.toLowerCase() == id
          : _local(u.whatsapp) == _local(id);
      if (match) {
        found = u;
        break;
      }
    }
    if (found == null) throw InvalidCredentialsException();
    // Uma senha trocada nesta "sessão" ganha à do db.json (simula o servidor).
    final changed = (await SharedPreferences.getInstance())
        .getString(_passwordKey(_idOf(found)));
    if ((changed ?? found.password) != password) {
      throw InvalidCredentialsException();
    }
    return AuthSession(tokens: _tokens(_idOf(found)), user: toUser(found));
  }

  @override
  Future<AuthSession> register(RegisterData data) async {
    await Future<void>.delayed(_delay);
    final accounts = await _savedAccounts();
    if (accounts.any((a) => (a['user'] as Map)['email'].toString().toLowerCase() == data.email.toLowerCase())) {
      throw const ApiException(statusCode: 422, message: 'Este email já está cadastrado.', code: 'email_taken');
    }
    final user = User(
      id: 10000 + DateTime.now().millisecondsSinceEpoch % 900000,
      name: data.name, email: data.email, phone: data.phone, cpf: data.cpf,
      birthDate: data.birthDate, gender: data.gender,
      address: Address(city: data.city, state: data.state),
    );
    accounts.add({'user': user.toJson(), 'password': data.password});
    await _saveAccounts(accounts);
    return AuthSession(tokens: _tokens(user.id), user: user);
  }

  @override
  Future<AuthTokens> refresh(String refreshToken) async {
    await Future<void>.delayed(_delay);
    final id = int.tryParse(refreshToken.split('-').elementAtOrNull(2) ?? '');
    if (id == null) {
      throw const ApiException(
          statusCode: 401, message: 'Refresh inválido', code: 'refresh_invalid');
    }
    return _tokens(id);
  }

  @override
  Future<void> logout() async {
    // Sem latência: o logout é best-effort e a UI não espera por ele.
  }

  static String _profileKey(int id) => 'mock.profile.$id';
  static String _passwordKey(int id) => 'mock.password.$id';

  Future<User?> _override(int id) async {
    final raw =
        (await SharedPreferences.getInstance()).getString(_profileKey(id));
    return raw == null
        ? null
        : User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<User> me() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final tokens = await _ref.read(tokenStorageProvider).readTokens();
    final id = int.tryParse(tokens?.accessToken.split('-').last ?? '');
    if (id == null) {
      throw const ApiException(
          statusCode: 401, message: 'Não autenticado', code: 'token_invalid');
    }
    // Contas criadas no modo local/demo ficam persistidas neste dispositivo.
    for (final account in await _savedAccounts()) {
      final savedUser = User.fromJson(Map<String, dynamic>.from(account['user'] as Map));
      if (savedUser.id == id) return (await _override(id)) ?? savedUser;
    }
    // Edições de perfil desta "sessão" ganham à base fixa (simula o servidor).
    final edited = await _override(id);
    if (edited != null) return edited;
    for (final u in _db.users) {
      if (_idOf(u) == id) return toUser(u);
    }
    final cached = await _ref.read(tokenStorageProvider).readUser();
    if (cached != null && cached.id == id) return cached;
    throw const ApiException(
        statusCode: 401, message: 'Não autenticado', code: 'token_invalid');
  }

  @override
  Future<User> updateProfile(ProfileUpdate data) async {
    await Future<void>.delayed(_delay);
    final current = await me();
    final updated = current.copyWith(
      name: data.name,
      phone: toCanonicalPhone(data.phone),
      birthDate: data.birthDate,
      gender: data.gender,
      address: Address(
        street: data.street,
        number: data.number,
        district: data.district,
        city: data.city,
        state: data.state,
        cep: data.cep,
        lat: data.lat,
        lng: data.lng,
      ),
    );
    await (await SharedPreferences.getInstance())
        .setString(_profileKey(current.id), jsonEncode(updated.toJson()));
    return updated;
  }

  @override
  Future<void> changePassword(
      {required String currentPassword, required String password}) async {
    await Future<void>.delayed(_delay);
    final user = await me();
    final prefs = await SharedPreferences.getInstance();
    // Senha actual: a que já foi trocada nesta sessão, ou a do db.json,
    // ou o `123456` das contas de teste.
    final expected = prefs.getString(_passwordKey(user.id)) ??
        _db.users
            .where((u) => _idOf(u) == user.id)
            .map((u) => u.password)
            .firstOrNull ??
        '123456';
    if (currentPassword != expected) throw WrongPasswordException();
    await prefs.setString(_passwordKey(user.id), password);
  }

  @override
  Future<void> resendVerificationEmail() => GoogleAuth.currentUser != null
      ? GoogleAuth.resendVerification()
      : Future<void>.delayed(_delay);

  @override
  Future<PasswordChallenge> forgotPassword({required String identifier}) async {
    await Future<void>.delayed(_delay);
    return PasswordChallenge(
      challengeId: 'mock-challenge-${DateTime.now().millisecondsSinceEpoch}',
      channel: 'email',
    );
  }

  @override
  Future<String> verifyOtp(
      {required String challengeId, required String code}) async {
    await Future<void>.delayed(_delay);
    if (code != otpCode) {
      throw const ApiException(
        statusCode: 422,
        message: 'Código inválido ou expirado.',
        fieldErrors: {
          'code': ['Código inválido ou expirado.'],
        },
      );
    }
    return 'mock-reset-token';
  }

  @override
  Future<void> resetPassword(
          {required String resetToken, required String password}) =>
      Future<void>.delayed(_delay);
}
