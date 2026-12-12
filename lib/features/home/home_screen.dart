import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/layout/adaptive_grid.dart';
import '../../core/layout/content_width.dart';
import '../../core/layout/window_class.dart';
import '../../core/router/app_router.dart';
import '../../core/router/navigation_ext.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_layout.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/async_error_view.dart';
import '../../core/widgets/email_unverified_banner.dart';
import '../../core/widgets/market_logo.dart';
import '../../core/widgets/market_summary_card.dart';
import '../../l10n/generated/app_localizations.dart';
import '../auth/application/auth_controller.dart';
import '../content/application/content_providers.dart';
import '../map/application/nearby_origin.dart';
import '../markets/application/markets_providers.dart';
import '../markets/domain/market.dart';
import 'widgets/banner_carousel.dart';

/// Home: saudação + endereço, banners e mercados próximos da API.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Limite de espera do pull-to-refresh.
  static const _refreshTimeout = Duration(seconds: 8);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value?.user;
    // Origem exacta (GPS ou morada) para a distância mostrada; o pedido
    // à API usa a origem "grossa" (nearbyOriginProvider).
    final origin = ref.watch(exactOriginProvider);
    final nearbyAsync = ref.watch(nearbyMarketsProvider(MarketType.market));
    final bannersAsync = ref.watch(bannersProvider);

    return Scaffold(
      body: SafeArea(
        // Se um refresh falhar, fica o que já estava no ecrã: `skipError`
        // ignora o erro quando há dados, e `skipLoadingOnReload` evita o
        // spinner enquanto o Riverpod volta a tentar sozinho (retry). O erro
        // só aparece quando ainda não há nada para mostrar.
        child: nearbyAsync.when(
          skipError: true,
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => AsyncErrorView(
            error: e,
            onRetry: () => ref.invalidate(nearbyMarketsProvider),
          ),
          data: (fetched) {
            // A lista vem ordenada pela origem "grossa" do pedido; a distância
            // mostrada usa a origem exacta. Ordenar aqui pela exacta mantém
            // ordem e quilómetros coerentes (ex.: morada editada a < 2 km).
            final nearby = origin == null
                ? fetched
                : ([...fetched]..sort((a, b) => (a.distanceFrom(origin) ?? 0)
                    .compareTo(b.distanceFrom(origin) ?? 0)));
            // Pull-to-refresh: a home nunca é desmontada (IndexedStack).
            return RefreshIndicator(
              color: AppColors.teal,
              onRefresh: () async {
                final messenger = ScaffoldMessenger.of(context);
                ref.invalidate(bannersProvider);
                ref.invalidate(nearbyMarketsProvider);
                try {
                  // Com o retry automático do Riverpod o future só falha
                  // depois de esgotar as tentativas — o indicador não pode
                  // ficar a rodar esse tempo todo.
                  await ref
                      .read(nearbyMarketsProvider(MarketType.market).future)
                      .timeout(_refreshTimeout);
                } catch (_) {
                  // Sem rede ou demorou demais: mantém a lista e avisa, sem
                  // excepção solta.
                  messenger
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text(l10n.loadError)));
                }
              },
              child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              children: [
                // ── Cabeçalho ────────────────────────────────────────
                Padding(
                  padding: contentPadding(
                    context,
                    maxWidth: AppLayout.maxGridWidth,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.homeWelcome(user?.firstName ?? ''),
                              style: AppTypography.display
                                  .copyWith(fontSize: 26),
                            ),
                            if (user != null &&
                                user.address.short.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                children: [
                                  const Icon(Icons.place_outlined,
                                      size: 14, color: AppColors.grey),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Text(
                                      user.address.short,
                                      style: AppTypography.caption,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      // Galeria do design system: ferramenta interna, só
                      // em debug.
                      if (ref.watch(devToolsProvider))
                        IconButton(
                          tooltip: l10n.designSystem,
                          onPressed: () =>
                              context.push(AppRoutes.designSystem),
                          icon: const Icon(Icons.palette_outlined),
                        ),
                      // Avatar → perfil (o sair vive lá). Com a rail o avatar
                      // está no fim dela.
                      if (context.isCompact)
                        Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: InkWell(
                          onTap: () => context.push(AppRoutes.profile),
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.tealSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              (user?.firstName ?? '?')
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: AppTypography.title.copyWith(
                                  color: AppColors.tealDark),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // ── Email por confirmar (D1) ─────────────────────────
                if (user != null && !user.emailVerified) ...[
                  const EmailUnverifiedBanner(),
                  const SizedBox(height: AppSpacing.lg),
                ],

                // ── Banners ──────────────────────────────────────────
                BannerCarousel(banners: bannersAsync.value ?? const []),
                if ((bannersAsync.value ?? const []).isNotEmpty)
                  const SizedBox(height: AppSpacing.xxl),

                // ── Atalhos ──────────────────────────────────────────
                Padding(
                  padding: contentPadding(
                    context,
                    maxWidth: AppLayout.maxGridWidth,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ShortcutCard(
                          label: l10n.shortcutProducts,
                          icon: Icons.shopping_basket_rounded,
                          tint: AppTints.grocery,
                          onTap: () => context.go(AppRoutes.search),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _ShortcutCard(
                          label: l10n.shortcutFuel,
                          icon: Icons.local_gas_station_rounded,
                          tint: AppTints.fuel,
                          onTap: () => context.push(AppRoutes.fuel),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _ShortcutCard(
                          label: 'Buscar com IA',
                          icon: Icons.auto_awesome,
                          tint: AppTints.grocery,
                          onTap: () => context.push(AppRoutes.aiSearch),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxxl),

                // ── Mercados próximos ────────────────────────────────
                Padding(
                  padding: contentPadding(
                    context,
                    maxWidth: AppLayout.maxGridWidth,
                  ),
                  child: Text(
                    l10n.nearbyMarkets.toUpperCase(),
                    style: AppTypography.label
                        .copyWith(color: AppColors.grey, letterSpacing: 1),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Builder(builder: (context) {
                  final padding = contentPadding(context,
                      maxWidth: AppLayout.maxGridWidth);
                  final width = paneWidthOf(context) - padding.horizontal;
                  final columns = gridColumnsFor(
                      width, widthClassFor(paneWidthOf(context)));
                  // Telefone: 3 mercados; grelha: 2 linhas cheias.
                  final shown =
                      nearby.take(columns == 1 ? 3 : columns * 2).toList();
                  return Padding(
                    padding: padding,
                    child: Column(
                      children: [
                        for (var r = 0;
                            r < gridRowCount(shown.length, columns);
                            r++) ...[
                          GridRow(
                            columns: columns,
                            children: [
                              for (final market in shown
                                  .skip(r * columns)
                                  .take(columns))
                                _NearbyMarketCard(
                                  market: market,
                                  origin: origin,
                                  onTap: () => context.openMarket(market.id),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    ),
                  );
                }),
                const SizedBox(height: AppSpacing.lg),
              ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.label,
    required this.icon,
    required this.tint,
    required this.onTap,
  });

  final String label;
  final IconData icon;

  /// Cor do atalho: o cartão inteiro fica tingido, o ícone num quadrado
  /// branco.
  final AppTint tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tint.background,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, size: 26, color: tint.foreground),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(label, style: AppTypography.title),
            ],
          ),
        ),
      ),
    );
  }
}

class _NearbyMarketCard extends StatelessWidget {
  const _NearbyMarketCard({required this.market, this.origin, this.onTap});

  final Market market;
  final LatLng? origin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final distance = market.distanceFrom(origin)?.toStringAsFixed(1);
    final rating = market.rating;
    // Sem logótipo, a inicial ganha uma cor própria do mercado.
    final tint = AppTints.forName(market.tradeName);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tint.background,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            clipBehavior: Clip.antiAlias,
            child: MarketLogo(
              url: market.logoUrl,
              size: 48,
              shape: BoxShape.rectangle,
              borderRadius: BorderRadius.circular(AppRadius.md),
              fallback: Text(
                market.tradeName[0].toUpperCase(),
                style:
                    AppTypography.title.copyWith(color: tint.foreground),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  market.tradeName,
                  style: AppTypography.bodyStrong,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (distance != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.near_me_rounded,
                              size: 13, color: AppColors.grey),
                          const SizedBox(width: 3),
                          Text('± $distance km',
                              style: AppTypography.caption),
                        ],
                      ),
                    if (rating != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RatingStars(rating: rating, size: 13),
                          const SizedBox(width: 3),
                          Text(rating.toStringAsFixed(1),
                              style: AppTypography.caption),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.grey),
        ],
          ),
        ),
      ),
    );
  }
}
