import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Histórico de pesquisas — local, em `shared_preferences` (E2).
class SearchHistoryController extends AsyncNotifier<List<String>> {
  static const _key = 'search.history';
  static const _max = 8;

  @override
  Future<List<String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? const [];
  }

  Future<void> _save(List<String> items) async {
    state = AsyncData(items);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, items);
  }

  Future<void> add(String term) async {
    final trimmed = term.trim();
    if (trimmed.isEmpty) return;
    final current = state.value ?? const <String>[];
    final items = [
      trimmed,
      ...current.where((e) => e.toLowerCase() != trimmed.toLowerCase()),
    ];
    await _save(items.take(_max).toList());
  }

  Future<void> remove(String term) async =>
      _save([...(state.value ?? const [])]..remove(term));

  Future<void> clear() async => _save(const []);
}

final searchHistoryProvider =
    AsyncNotifierProvider<SearchHistoryController, List<String>>(
        SearchHistoryController.new);
