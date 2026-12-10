import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../../../core/router/navigation_ext.dart';
import '../../../core/layout/content_width.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/async_error_view.dart';
import '../../../core/widgets/market_logo.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../content/application/content_providers.dart';
import '../../content/domain/content.dart';
import '../domain/notification_catalog.dart';
import '../../push/application/push_controller.dart';
import '../../push/domain/push_state.dart';

/// Notificações da API (E3): apagar (swipe) e limpar tudo optimistas,
/// acesso às preferências.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  String _ago(AppLocalizations l10n, DateTime createdAt) {
    final minutes = DateTime.now().difference(createdAt).inMinutes.clamp(0, 1 << 30);
    if (minutes < 60) return l10n.timeAgo(l10n.agoMinutes(minutes));
    if (minutes < 1440) return l10n.timeAgo(l10n.agoHours(minutes ~/ 60));
    return l10n.timeAgo(l10n.agoDays(minutes ~/ 1440));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navAlerts),
        actions: [
          IconButton(
            tooltip: l10n.notifSettingsTitle,
            onPressed: () => context.openDetail(AppRoutes.notificationSettings),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AsyncErrorView(
          error: e,
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
        data: (notifications) => notifications.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.tealSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.notifications_none_rounded,
                          size: 44, color: AppColors.tealDark),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(l10n.notifEmpty, style: AppTypography.title),
                  ],
                ),
              )
            : ListView(
                padding: contentPadding(
                  context,
                  top: AppSpacing.screen,
                  bottom: AppSpacing.screen,
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => ref
                          .read(notificationsProvider.notifier)
                          .clearAll(),
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 18),
                      label:
                          Text(l10n.notifClearAll(notifications.length)),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final n in notifications) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      child: Slidable(
                        key: ValueKey(n.id),
                        endActionPane: ActionPane(
                          motion: const ScrollMotion(),
                          extentRatio: 0.28,
                          children: [
                            SlidableAction(
                              onPressed: (_) => ref
                                  .read(notificationsProvider.notifier)
                                  .dismiss(n.id),
                              backgroundColor: AppColors.error,
                              foregroundColor: Colors.white,
                              icon: Icons.delete_outline_rounded,
                              label: l10n.notifDelete,
                            ),
                          ],
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          color: AppColors.surface,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _NotificationAvatar(notification: n),
                              const SizedBox(width: AppSpacing.lg),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    if (n.type.name != null) ...[
                                      Text(
                                        n.type.name!.toUpperCase(),
                                        style: AppTypography.label.copyWith(
                                            color: NotificationCatalog.tone(
                                                    n.type.color)
                                                .foreground),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                    ],
                                    Text(n.title,
                                        style: AppTypography.body.copyWith(
                                            color: AppColors.ink)),
                                    if (n.body != null) ...[
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(n.body!,
                                          style: AppTypography.caption),
                                    ],
                                    if (n.imageUrl != null) ...[
                                      const SizedBox(height: AppSpacing.md),
                                      _NotificationImage(
                                        url: n.imageUrl!,
                                        stillUrl: n.imageStillUrl,
                                      ),
                                    ],
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(_ago(l10n, n.createdAt),
                                        style: AppTypography.caption),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (ref.read(notificationsProvider.notifier).hasMore)
                    Center(
                      child: TextButton.icon(
                        onPressed: () => ref
                            .read(notificationsProvider.notifier)
                            .loadMore(),
                        icon: const Icon(Icons.expand_more_rounded),
                        label: Text(l10n.loadMore),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Logótipo do mercado quando existe; senão o ícone do tipo na cor dele.
class _NotificationAvatar extends StatelessWidget {
  const _NotificationAvatar({required this.notification});

  final AppNotification notification;

  static const _size = 44.0;

  @override
  Widget build(BuildContext context) {
    final type = notification.type;
    final tone = NotificationCatalog.tone(type.color);
    final typeIcon = Container(
      key: const Key('notification-type-icon'),
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Icon(
        NotificationCatalog.icon(type.icon),
        size: 22,
        color: tone.foreground,
      ),
    );
    final logo = notification.market?.logoUrl;
    if (logo == null) return typeIcon;
    // O mesmo componente dos pins e das listas: o logótipo cabe inteiro
    // (não é cortado) e, a carregar ou em erro, fica o ícone do tipo.
    return Semantics(
      label: notification.market!.name,
      image: true,
      child: MarketLogo(
        key: const Key('notification-market-logo'),
        url: logo,
        size: _size,
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(AppRadius.md),
        fallback: typeIcon,
      ),
    );
  }
}

/// Imagem da campanha em cartão 2:1.
///
/// A imagem pode ser um GIF animado. A versão parada ([stillUrl]) aparece
/// enquanto ele carrega e fica no lugar dele quando o sistema pede menos
/// animação ("Remover animações" / "Reduzir movimento").
class _NotificationImage extends StatelessWidget {
  const _NotificationImage({required this.url, this.stillUrl});

  final String url;
  final String? stillUrl;

  static const _placeholder = ColoredBox(color: AppColors.background);

  Widget _still(String still) => Image.network(
        still,
        key: const Key('notification-image-still'),
        fit: BoxFit.cover,
        cacheWidth: 800,
        errorBuilder: (_, _, _) => _placeholder,
      );

  @override
  Widget build(BuildContext context) {
    final still = stillUrl;
    final Widget image;
    if (still != null && MediaQuery.disableAnimationsOf(context)) {
      image = _still(still);
    } else {
      // Numa imagem que não é GIF o servidor manda a mesma nas duas.
      final waiting = still == null || still == url ? _placeholder : _still(still);
      image = Image.network(
        url,
        key: const Key('notification-image'),
        fit: BoxFit.cover,
        cacheWidth: 800,
        errorBuilder: (_, _, _) => waiting,
        frameBuilder: (_, child, frame, sync) =>
            sync || frame != null ? child : waiting,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AspectRatio(aspectRatio: 2, child: image),
    );
  }
}

/// Duas camadas: o push **neste dispositivo** (permissão do SO + token) e
/// as categorias no servidor (toggles optimistas).
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // A permissão pode ter mudado nas definições do telemóvel.
    Future.microtask(
        () => ref.read(pushControllerProvider.notifier).refreshPermission());
  }

  Future<void> _toggleDevice(bool on) async {
    final l10n = AppLocalizations.of(context);
    final push = ref.read(pushControllerProvider.notifier);
    setState(() => _busy = true);
    try {
      await (on ? push.enable() : push.disable());
    } catch (_) {
      // Permissão dada mas o registo no servidor falhou.
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.pushRegisterError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final push = ref.watch(pushControllerProvider);
    final prefs = ref.watch(notificationPrefsProvider).value ??
        const NotificationPrefs();
    final unsupported = push.permission == PushPermission.unsupported;

    final status = switch (push.permission) {
      PushPermission.unsupported => l10n.pushStatusUnsupported,
      PushPermission.denied ||
      PushPermission.permanentlyDenied =>
        l10n.pushStatusDenied,
      _ => push.isActive ? l10n.pushStatusOn : l10n.pushStatusOff,
    };

    final labels = {
      'newFeatures': l10n.notifNewFeatures,
      'newsletter': l10n.notifNewsletter,
      'offers': l10n.notifOffers,
      'rewards': l10n.notifRewards,
      'sounds': l10n.notifSounds,
    };

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(l10n.notifSettingsTitle),
      ),
      body: ListView(
        padding: contentPadding(
          context,
          top: AppSpacing.screen,
          bottom: AppSpacing.screen,
        ),
        children: [
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  title: Text(l10n.pushDeviceToggle,
                      style: AppTypography.bodyStrong
                          .copyWith(color: AppColors.ink)),
                  subtitle: Text(status,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.inkSoft)),
                  value: push.isActive,
                  onChanged: unsupported || _busy ? null : _toggleDevice,
                ),
                if (push.needsSettings)
                  Padding(
                    padding: const EdgeInsets.only(
                        left: AppSpacing.sm, bottom: AppSpacing.sm),
                    child: TextButton(
                      onPressed: () => ref
                          .read(pushControllerProvider.notifier)
                          .openSettings(),
                      child: Text(l10n.pushOpenSettings),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(l10n.pushCategories,
              style: AppTypography.label.copyWith(color: AppColors.inkSoft)),
          if (!push.isActive) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.pushCategoriesHint,
                style:
                    AppTypography.caption.copyWith(color: AppColors.inkSoft)),
          ],
          const SizedBox(height: AppSpacing.sm),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, e) in labels.entries.indexed) ...[
                  if (i > 0)
                    const Divider(
                        indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                  SwitchListTile(
                    title: Text(e.value,
                        style: AppTypography.body
                            .copyWith(color: AppColors.ink)),
                    value: prefs[e.key],
                    onChanged: (v) => ref
                        .read(notificationPrefsProvider.notifier)
                        .toggle(e.key, v),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
