import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/content_repository.dart';

final bannersProvider = FutureProvider<List<Banner>>(
    (ref) => ref.watch(contentRepositoryProvider).banners());

/// Notificações com apagar optimista e "carregar mais" (cursor).
class NotificationsController extends AsyncNotifier<List<AppNotification>> {
  String? _nextCursor;
  bool _loadingMore = false;

  bool get hasMore => _nextCursor != null;

  @override
  Future<List<AppNotification>> build() async {
    final page = await ref.watch(contentRepositoryProvider).notifications();
    _nextCursor = page.nextCursor;
    return page.items;
  }

  Future<void> loadMore() async {
    final cursor = _nextCursor;
    final current = state.value;
    if (cursor == null || current == null || _loadingMore) return;
    _loadingMore = true;
    try {
      final page = await ref
          .read(contentRepositoryProvider)
          .notifications(cursor: cursor);
      _nextCursor = page.nextCursor;
      state = AsyncData([...current, ...page.items]);
    } finally {
      _loadingMore = false;
    }
  }

  Future<void> dismiss(int id) async {
    final before = state.value ?? const <AppNotification>[];
    state = AsyncData([for (final n in before) if (n.id != id) n]);
    try {
      await ref.read(contentRepositoryProvider).dismiss(id);
    } catch (_) {
      state = AsyncData(before);
      rethrow;
    }
  }

  Future<void> clearAll() async {
    final before = state.value ?? const <AppNotification>[];
    state = const AsyncData([]);
    try {
      await ref.read(contentRepositoryProvider).dismissAll();
    } catch (_) {
      state = AsyncData(before);
      rethrow;
    }
  }
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsController, List<AppNotification>>(
        NotificationsController.new);

/// Contagem para o badge da bottom nav (1.ª página).
final notificationsCountProvider = Provider<int>(
    (ref) => ref.watch(notificationsProvider).value?.length ?? 0);

/// Preferências de notificações no servidor, com toggle optimista.
class NotificationPrefsController extends AsyncNotifier<NotificationPrefs> {
  @override
  Future<NotificationPrefs> build() =>
      ref.watch(contentRepositoryProvider).prefs();

  Future<void> toggle(String key, bool value) async {
    final before = state.value ?? const NotificationPrefs();
    final next = before.withKey(key, value);
    state = AsyncData(next);
    try {
      state = AsyncData(
          await ref.read(contentRepositoryProvider).savePrefs(next));
    } catch (_) {
      state = AsyncData(before);
      rethrow;
    }
  }
}

final notificationPrefsProvider =
    AsyncNotifierProvider<NotificationPrefsController, NotificationPrefs>(
        NotificationPrefsController.new);
