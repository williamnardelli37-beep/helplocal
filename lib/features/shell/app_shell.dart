import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/window_class.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_layout.dart';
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
    final branch = [0, 1, 2, 4][i];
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
    // A lista agora fica dentro da Pesquisa; não existe mais destino Compras.
    final destinations = [
      (Icons.home_outlined, Icons.home_rounded, l10n.navHome, 0, 0),
      (Icons.place_outlined, Icons.place_rounded, l10n.navPlaces, 0, 1),
      (Icons.search_rounded, Icons.search_rounded, l10n.navSearch, cartCount, 2),
      (Icons.notifications_outlined, Icons.notifications_rounded, l10n.navAlerts, notifCount, 4),
    ];

    final width = MediaQuery.sizeOf(context).width;
    // Telefones (compact): barra de navegação em baixo, como na v1.
    if (widthClassFor(width) == WidthClass.compact) {
      return Scaffold(
        body: shell,
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 9),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .78),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.white.withValues(alpha: .95)),
                  boxShadow: [BoxShadow(color: AppColors.tealStrong.withValues(alpha: .08), blurRadius: 22, offset: const Offset(0, 7))],
                ),
                child: NavigationBar(
                  backgroundColor: Colors.transparent,
                  // Ecrã externo do Fold / Split View: 5 rótulos não cabem.
                  labelBehavior: context.isNarrow
                      ? NavigationDestinationLabelBehavior.onlyShowSelected
                      : null,
                  selectedIndex: ([0, 1, 2, 4].indexOf(shell.currentIndex) < 0 ? 2 : [0, 1, 2, 4].indexOf(shell.currentIndex)),
                  onDestinationSelected: _onDestinationSelected,
                  destinations: [
                    for (final (icon, selected, label, count, branch) in destinations)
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
        ),
      );
    }

    // Tablets e dobráveis abertos: rail à esquerda. Só ícones (com
    // tooltip) até 1200 dp; com rótulos a partir daí (decisão A5).
    final extended = width >= AppBreakpoints.railExtended;
    final railWidth =
        extended ? AppLayout.railExtendedWidth : AppLayout.railWidth;
    return Scaffold(
      body: Row(
        children: [
          // Contentor próprio: a navegação lê-se como um bloco, antes do
          // conteúdo.
          Semantics(
            container: true,
            child: NavigationRail(
            key: const Key('app-rail'),
            extended: extended,
            minWidth: AppLayout.railWidth,
            minExtendedWidth: AppLayout.railExtendedWidth,
            labelType: NavigationRailLabelType.none,
            selectedIndex: ([0, 1, 2, 4].indexOf(shell.currentIndex) < 0 ? 2 : [0, 1, 2, 4].indexOf(shell.currentIndex)),
            onDestinationSelected: _onDestinationSelected,
            trailingAtBottom: true,
            trailing: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              child: _ProfileButton(extended: extended),
            ),
            destinations: [
              for (final (icon, selected, label, count, branch) in destinations)
                NavigationRailDestination(
                  icon: Tooltip(
                      message: extended ? '' : label,
                      child: badged(icon, count)),
                  selectedIcon: badged(selected, count),
                  label: Text(label),
                ),
            ],
          ),
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            // Os ecrãs medem-se pela largura sem a rail.
            child: PaneWidth(
              width: width - railWidth - 1,
              left: railWidth + 1,
              // Contentor próprio: a página aberta bloqueia a leitura do
              // que foi pintado antes dela **no mesmo contentor** — sem
              // isto a rail desaparecia para os leitores de ecrã.
              child: Semantics(container: true, child: shell),
            ),
          ),
        ],
      ),
    );
  }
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
                        style: AppTypography.bodyStrong),
                  ),
                ])
              : avatar,
        ),
      ),
    );
  }
}
