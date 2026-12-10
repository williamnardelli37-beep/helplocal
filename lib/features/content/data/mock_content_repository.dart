import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/mock/mock_db.dart';
import '../../../core/mock/mock_mappers.dart';
import '../../../core/network/paged.dart';
import 'content_repository.dart';

/// Conteúdo sobre o `db.json` — só em `flutter test`. Apagadas e
/// preferências ficam em `shared_preferences` (servidor simulado).
class MockContentRepository implements ContentRepository {
  MockContentRepository(Ref ref) : _map = MockMappers(ref.read(mockDbProvider));

  final MockMappers _map;

  static const dismissedKey = 'mock.notif.dismissed';
  static const prefsKey = 'mock.notif.prefs';

  @override
  Future<List<Banner>> banners() async => [
        for (final (i, b) in _map.db.banners.indexed) _map.banner(b, i),
      ];

  Future<Set<int>> _dismissed() async {
    final raw = (await SharedPreferences.getInstance()).getStringList(dismissedKey);
    return {for (final s in raw ?? const <String>[]) int.parse(s)};
  }

  @override
  Future<Paged<AppNotification>> notifications({String? cursor}) async {
    final dismissed = await _dismissed();
    final items = [
      for (final n in _map.db.notifications)
        if (!dismissed.contains(MockMappers.idOf(n.id))) _map.notification(n),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Paged(items: items);
  }

  Future<void> _dismissIds(Iterable<int> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final all = {...await _dismissed(), ...ids};
    await prefs.setStringList(dismissedKey, [for (final i in all) '$i']);
  }

  @override
  Future<void> dismiss(int id) => _dismissIds([id]);

  @override
  Future<void> dismissAll() =>
      _dismissIds([for (final n in _map.db.notifications) MockMappers.idOf(n.id)]);

  @override
  Future<NotificationPrefs> prefs() async {
    final raw = (await SharedPreferences.getInstance()).getString(prefsKey);
    if (raw == null) return const NotificationPrefs();
    return NotificationPrefs.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<NotificationPrefs> savePrefs(NotificationPrefs prefs) async {
    await (await SharedPreferences.getInstance())
        .setString(prefsKey, jsonEncode(prefs.toJson()));
    return prefs;
  }
}
