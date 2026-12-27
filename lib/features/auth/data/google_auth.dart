import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Login Google via Firebase. Configuração em `firebase_config.json`.
abstract final class GoogleAuth {
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _sender = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _project = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static bool ready = false;

  /// Chave de site do reCAPTCHA Enterprise (pública).
  static const appCheckKey = String.fromEnvironment('RECAPTCHA_SITE_KEY');

  static Future<void> init() async {
    if ([_apiKey, _appId, _sender, _project].any((v) => v.isEmpty)) return;
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: _apiKey,
          appId: _appId,
          messagingSenderId: _sender,
          projectId: _project,
          authDomain: '$_project.firebaseapp.com',
        ),
      );
      // App Check: ligado quando houver a chave (ver SEGURANCA.md).
      if (appCheckKey.isNotEmpty) {
        await FirebaseAppCheck.instance.activate(
          providerWeb: ReCaptchaEnterpriseProvider(appCheckKey),
        );
      }
      ready = true;
    } catch (error) {
      debugPrint('Firebase indisponível: $error');
    }
  }

  static String describe(Object error) => switch (
          error is FirebaseAuthException ? error.code : '') {
        'unauthorized-domain' => 'Adicione 127.0.0.1 aos domínios autorizados no Firebase.',
        'operation-not-allowed' => 'Ative o provedor Google no Firebase.',
        'popup-blocked' => 'Libere o pop-up no navegador e tente de novo.',
        'popup-closed-by-user' => 'Login cancelado.',
        'network-request-failed' => 'Sem conexão com a internet.',
        _ => 'Não foi possível entrar com o Google.',
      };

  static Future<({String uid, String name, String email, bool verified})> signIn() async {
    final provider = GoogleAuthProvider();
    final result = kIsWeb
        ? await FirebaseAuth.instance.signInWithPopup(provider)
        : await FirebaseAuth.instance.signInWithProvider(provider);
    final user = result.user!;
    final email = user.email ?? '';
    return (
      uid: user.uid,
      name: user.displayName ?? email,
      email: email,
      verified: user.emailVerified,
    );
  }

  static Future<({String uid, String name, String email, bool verified})> withEmail(
      String email, String password,
      {String? newName}) async {
    final auth = FirebaseAuth.instance;
    final result = newName == null
        ? await auth.signInWithEmailAndPassword(email: email, password: password)
        : await auth.createUserWithEmailAndPassword(
            email: email, password: password);
    final user = result.user!;
    if (newName != null) {
      await user.updateDisplayName(newName);
      try {
        await user.sendEmailVerification();
      } catch (error) {
        // A conta já existe; o aviso na home permite reenviar.
        debugPrint('E-mail de confirmação não enviado: $error');
      }
    }
    return (
      uid: user.uid,
      name: newName ?? user.displayName ?? email,
      email: email,
      verified: user.emailVerified,
    );
  }

  static Future<void> resetPassword(String email) =>
      FirebaseAuth.instance.sendPasswordResetEmail(email: email);

  static User? get currentUser =>
      ready ? FirebaseAuth.instance.currentUser : null;

  /// Se o e-mail já foi confirmado (consulta o Firebase de novo).
  static Future<bool> emailVerified() async {
    if (!ready) return false;
    final first = await FirebaseAuth.instance.authStateChanges().first;
    if (first == null) return false;
    await first.reload();
    return FirebaseAuth.instance.currentUser?.emailVerified ?? false;
  }

  static Future<void> resendVerification() async =>
      currentUser?.sendEmailVerification();

  static bool get usesPassword =>
      currentUser?.providerData.any((p) => p.providerId == 'password') ?? false;

  /// Confirma a identidade, apaga os dados (`beforeDelete`) e a conta.
  static Future<void> deleteAccount(
      {String? password, required Future<void> Function() beforeDelete}) async {
    final user = currentUser!;
    if (usesPassword) {
      await user.reauthenticateWithCredential(EmailAuthProvider.credential(
          email: user.email!, password: password ?? ''));
    } else if (kIsWeb) {
      await user.reauthenticateWithPopup(GoogleAuthProvider());
    } else {
      await user.reauthenticateWithProvider(GoogleAuthProvider());
    }
    await beforeDelete();
    await user.delete();
  }

  static Future<void> signOut() async {
    if (ready) await FirebaseAuth.instance.signOut();
  }
}
