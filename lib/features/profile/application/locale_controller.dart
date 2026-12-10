import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Idioma escolhido pelo utilizador (`null` = seguir o sistema).
class LocaleController extends AsyncNotifier<Locale?> {
  static const _key = 'app.locale';

  @override
  Future<Locale?> build() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_key);
    return code == null ? null : Locale(code);
  }

  Future<void> setLocale(String? languageCode) async {
    state = AsyncData(languageCode == null ? null : Locale(languageCode));
    final prefs = await SharedPreferences.getInstance();
    if (languageCode == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, languageCode);
    }
  }
}

final localeProvider =
    AsyncNotifierProvider<LocaleController, Locale?>(LocaleController.new);
