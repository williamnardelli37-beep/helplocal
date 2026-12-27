
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/window_class.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/glass_surface.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/generated/app_localizations.dart';
import '../auth/application/auth_controller.dart';
import '../cart/application/cart_controller.dart';
import '../content/application/content_providers.dart';
import '../markets/application/markets_providers.dart';
import '../push/application/push_controller.dart';

/// Casca autenticada do app: mantém o estado de cada separador
/// (IndexedStack) e navegação principal: barra em baixo nos telefones,
/// rail à esquerda em tablets e dobráveis abertos. A lista fica dentro da Pesquisa.
///
/// Refresca os mercados próximos ao entrar em Início/Locais e ao voltar do
/// segundo plano — esses ecrãs nunca são desmontados.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  static const _homeIndex = 0;
  static const _placesIndex = 1;

  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: _onResume,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle; // regista o listener
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onResume() {
    _refreshNearby();
    // A permissão de notificações pode ter mudado nas definições.
    ref.read(pushControllerProvider.notifier).onResume();
  }

  void _refreshNearby() => ref.invalidate(nearbyMarketsProvider);

  void _onDestinationSelected(int i) {
    if (i == _homeIndex || i == _placesIndex) _refreshNearby();
    final branch = [0, 1, 3, 2, 4][i];
    widget.shell.goBranch(branch, initialLocation: branch == widget.shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shell = widget.shell;
    final cartCount = ref.watch(cartCountProvider);
    final notifCount = ref.watch(notificationsCountProvider);

    Widget badged(IconData icon, int count) => Badge(
          isLabelVisible: count > 0,
          label: Text('$count'),
          child: Icon(icon),
        );
    // Ordem nova: o carrinho fica no centro.
    final destinations = [
      (Icons.home_outlined, Icons.home_rounded, l10n.navHome, 0, 0),
      (Icons.place_outlined, Icons.place_rounded, l10n.navPlaces, 0, 1),
      (Icons.shopping_cart_outlined, Icons.shopping_cart_rounded, 'Carrinho', cartCount, 3),
      (Icons.search_rounded, Icons.search_rounded, l10n.navSearch, 0, 2),
      (Icons.notifications_outlined, Icons.notifications_rounded, l10n.navAlerts, notifCount, 4),
    ];
    final found = destinations.indexWhere((d) => d.$5 == shell.currentIndex);
    final selectedIndex = found < 0 ? 0 : found;

    final width = MediaQuery.sizeOf(context).width;
    if (widthClassFor(width) == WidthClass.compact) {
      return Scaffold(
        body: shell,
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: GlassSurface(
              tint: AppColors.ink,
              opacity: .82,
              radius: 36,
              child: NavigationBar(
                backgroundColor: Colors.transparent,
                labelBehavior: context.isNarrow
                    ? NavigationDestinationLabelBehavior.onlyShowSelected
                    : null,
                selectedIndex: selectedIndex,
                onDestinationSelected: _onDestinationSelected,
                destinations: [
                  for (final (icon, selected, label, count, _) in destinations)
                    NavigationDestination(
                      icon: badged(icon, count),
                      selectedIcon: badged(selected, count),
                      label: label,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final labels = width >= 900;
    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: GlassSurface(
                key: const Key('app-rail'),
                tint: AppColors.ink,
                opacity: .86,
                radius: 36,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    if (labels)
                      Text('HelpLocal',
                          style: AppTypography.title.copyWith(color: Colors.white)),
                    Expanded(
                      // Encolhe os itens quando não cabem, em vez de cortar.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < destinations.length; i++)
                            _TopItem(
                              icon: badged(
                                  i == selectedIndex
                                      ? destinations[i].$2
                                      : destinations[i].$1,
                                  destinations[i].$4),
                              label: destinations[i].$3,
                              showLabel: labels,
                              selected: i == selectedIndex,
                              onTap: () => _onDestinationSelected(i),
                            ),
                        ],
                        ),
                      ),
                    ),
                    const _ProfileButton(extended: false),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: PaneWidth(
                width: width,
                left: 0,
                child: Semantics(container: true, child: shell),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopItem extends StatelessWidget {
  const _TopItem({
    required this.icon,
    required this.label,
    required this.showLabel,
    required this.selected,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final bool showLabel, selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Tooltip(
          message: showLabel ? '' : label,
          child: Material(
            color: selected ? AppColors.tealStrong : Colors.transparent,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: IconTheme(
                  data: const IconThemeData(color: Colors.white),
                  child: Row(children: [
                    icon,
                    if (showLabel)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(label,
                            style: AppTypography.bodyStrong
                                .copyWith(color: Colors.white)),
                      ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Avatar do utilizador no fim da rail → perfil.
class _ProfileButton extends ConsumerWidget {
  const _ProfileButton({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value?.user;
    final initial = (user?.firstName ?? '?').substring(0, 1).toUpperCase();
    final avatar = CircleAvatar(
      radius: 20,
      backgroundColor: AppColors.tealSoft,
      child: Text(initial,
          style: AppTypography.title.copyWith(color: AppColors.tealDark)),
    );
    return Tooltip(
      message: l10n.profileTitle,
      child: InkWell(
        key: const Key('rail-profile'),
        customBorder: const StadiumBorder(),
        onTap: () => context.push(AppRoutes.profile),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: extended
              ? Row(mainAxisSize: MainAxisSize.min, children: [
                  avatar,
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.md),
                    child: Text(user?.firstName ?? '',
                        style: AppTypography.bodyStrong
                            .copyWith(color: Colors.white)),
                  ),
                ])
              : avatar,
        ),
      ),
    );
  }
}
