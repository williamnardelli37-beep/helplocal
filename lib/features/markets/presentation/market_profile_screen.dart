import 'catalog_products.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/layout/content_width.dart';
import '../../../core/layout/sheet_anchor.dart';
import '../../../core/layout/window_class.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/hours.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/price_rank.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_error_view.dart';
import '../../../core/widgets/market_summary_card.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/product_tile.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/data/auth_repository.dart';
import '../../cart/application/cart_controller.dart';
import '../../catalog/domain/product.dart';
import '../application/markets_providers.dart';
import '../domain/market.dart';

enum _PriceSort { name, cheapest, expensive }

/// Perfil do mercado/posto: `GET /markets/{id}` + preços do
/// estabelecimento, avaliação via API e adição directa ao carrinho.
class MarketProfileScreen extends ConsumerStatefulWidget {
  const MarketProfileScreen({super.key, required this.marketId});

  final int marketId;

  @override
  ConsumerState<MarketProfileScreen> createState() =>
      _MarketProfileScreenState();
}

class _MarketProfileScreenState extends ConsumerState<MarketProfileScreen> {
  static const _searchDebounce = Duration(milliseconds: 300);

  String _query = '';
  Timer? _searchTimer;
  _PriceSort _sort = _PriceSort.name;
  bool _onlyBestHere = false;

  @override
  void dispose() {
    _searchTimer?.cancel();
    super.dispose();
  }

  /// Um pedido por pausa, não por tecla.
  void _onSearchChanged(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(_searchDebounce, () {
      if (mounted) setState(() => _query = value);
    });
  }

  String? _freshness(AppLocalizations l10n, DateTime? updatedAt) {
    if (updatedAt == null) return null;
    final minutes = DateTime.now().difference(updatedAt).inMinutes.clamp(0, 1 << 30);
    if (minutes < 60) return l10n.pricesFreshness(l10n.agoMinutes(minutes));
    if (minutes < 1440) {
      return l10n.pricesFreshness(l10n.agoHours(minutes ~/ 60));
    }
    return l10n.pricesFreshness(l10n.agoDays(minutes ~/ 1440));
  }

  String? _hoursLine(AppLocalizations l10n, Market market) {
    final hours = formatOpeningHours(market.hours, l10n);
    final open = switch (market.isOpen) {
      true => l10n.openNow,
      false => l10n.closedNow,
      null => null,
    };
    if (hours.isEmpty) return open;
    return open == null ? hours : '$hours · $open';
  }

  Future<void> _call(Market market) async {
    final phone = market.phone;
    if (phone == null) return;
    await launchUrl(Uri(scheme: 'tel', path: '+$phone'));
  }

  Future<void> _directions(Market market) async {
    final destination =
        '${market.location.latitude},${market.location.longitude}';
    await launchUrl(
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': destination,
      }),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _openRatingSheet(Market market) async {
    final l10n = AppLocalizations.of(context);
    final stars = await showModalBottomSheet<int>(
      context: context,
      anchorPoint: anchorOf(context),

      // Navegador de topo: as metades da dobra são calculadas na janela

      // inteira (o do separador começa depois da rail).

      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) => _RatingSheet(
        title: l10n.rateSheetTitle(market.tradeName),
        sendLabel: l10n.sendRating,
      ),
    );
    if (stars == null || !mounted) return;
    try {
      await ref
          .read(marketProfileProvider(widget.marketId).notifier)
          .rate(stars);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.thanksRating)));
    } catch (e) {
      if (!mounted) return;
      showWriteError(context, e,
          onResendEmail: () =>
              ref.read(authRepositoryProvider).resendVerificationEmail());
    }
  }

  void _addToCart(Product product) {
    final l10n = AppLocalizations.of(context);
    ref.read(cartControllerProvider.notifier).add(product, 1);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: Text(l10n.addedToCart(product.name))));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(marketProfileProvider(widget.marketId));

    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        // Contrato v1.2: mercado não activo (suspenso/pendente/rejeitado)
        // não existe para a API — 404 sem "tentar novamente".
        error: (e, _) => e is ApiException && e.statusCode == 404
            ? const _UnavailableView()
            : AsyncErrorView(
                error: e,
                onRetry: () =>
                    ref.invalidate(marketProfileProvider(widget.marketId)),
              ),
        data: (market) {
          final myRating = market.myEvaluation;
          final sortLabel = switch (_sort) {
            _PriceSort.name => l10n.sortByName,
            _PriceSort.cheapest => l10n.sortCheapest,
            _PriceSort.expensive => l10n.sortExpensive,
          };

          return ListView(
            padding: contentPadding(
              context,
              top: AppSpacing.screen,
              bottom: AppSpacing.screen,
            ),
            children: [
              MarketSummaryCard(
                name: market.tradeName,
                logoUrl: market.logoUrl,
                coverUrl: market.coverUrl,
                address: market.address.display,
                hours: _hoursLine(l10n, market),
                rating: market.rating,
                ratingCount: market.ratingCount,
                pricesFreshnessText: _freshness(l10n, market.pricesUpdatedAt),
                callLabel: l10n.actionCall,
                directionsLabel: l10n.actionDirections,
                shareLabel: l10n.actionShare,
                onCall: market.phone == null ? null : () => _call(market),
                onDirections: () => _directions(market),
                onShare: () => ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                      content: Text(l10n.featureComingSoon))),
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Avaliação do utilizador ──────────────────────────
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Builder(builder: (context) {
                  final prompt = myRating == null
                      ? Text(l10n.rateSheetTitle(market.tradeName),
                          style: AppTypography.bodyStrong)
                      : Row(
                          children: [
                            RatingStars(
                                rating: myRating.toDouble(), size: 18),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(
                                l10n.yourRating(myRating),
                                style: AppTypography.caption,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        );
                  final button = AppButton(
                    label: l10n.rateMarket,
                    variant: AppButtonVariant.tonal,
                    expanded: false,
                    dense: true,
                    icon: Icons.star_rounded,
                    onPressed: () => _openRatingSheet(market),
                  );
                  // Painel estreito (Locais em ecrã largo, Fold por fora):
                  // texto em cima, botão por baixo.
                  if (cardWidthOf(context) < 340) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        prompt,
                        const SizedBox(height: AppSpacing.md),
                        button,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: prompt),
                      const SizedBox(width: AppSpacing.md),
                      button,
                    ],
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // ── Preços ───────────────────────────────────────────
              Text(
                (market.isFuelStation ? l10n.fuelAtStation : l10n.pricesAtMarket)
                    .toUpperCase(),
                style: AppTypography.label
                    .copyWith(color: AppColors.grey, letterSpacing: 1),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (!market.isFuelStation) ...[
                AppSearchBar(
                  hint: l10n.searchInMarketHint,
                  onChanged: _onSearchChanged,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    PopupMenuButton<_PriceSort>(
                      initialValue: _sort,
                      onSelected: (v) => setState(() => _sort = v),
                      itemBuilder: (context) => [
                        PopupMenuItem(
                            value: _PriceSort.name,
                            child: Text(l10n.sortByName)),
                        PopupMenuItem(
                            value: _PriceSort.cheapest,
                            child: Text(l10n.sortCheapest)),
                        PopupMenuItem(
                            value: _PriceSort.expensive,
                            child: Text(l10n.sortExpensive)),
                      ],
                      child: Chip(
                        avatar: const Icon(Icons.swap_vert_rounded,
                            size: 18, color: AppColors.inkSoft),
                        label: Text(sortLabel),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: FilterChip(
                        label: Text(l10n.onlyBestHere),
                        selected: _onlyBestHere,
                        onSelected: (v) =>
                            setState(() => _onlyBestHere = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (catalogStores.contains(market.tradeName))
                  CatalogProducts(store: market.tradeName, query: _query)
                else
                _ProductPrices(
                  marketId: widget.marketId,
                  query: _query,
                  sort: _sort,
                  onlyCheapest: _onlyBestHere,
                  onAdd: _addToCart,
                ),
              ] else
                _FuelPrices(marketId: widget.marketId),
              const SizedBox(height: AppSpacing.xxl),
            ],
          );
        },
      ),
    );
  }
}

/// Lista de preços de um mercado (`GET /markets/{id}/prices`).
class _ProductPrices extends ConsumerWidget {
  const _ProductPrices({
    required this.marketId,
    required this.query,
    required this.sort,
    required this.onlyCheapest,
    required this.onAdd,
  });

  final int marketId;
  final String query;
  final _PriceSort sort;
  final bool onlyCheapest;
  final ValueChanged<Product> onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final request = (
      marketId: marketId,
      q: query,
      sort: sort == _PriceSort.name ? 'name' : 'price',
      onlyCheapest: onlyCheapest,
    );
    final prices = ref.watch(marketPricesProvider(request));

    return prices.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => AsyncErrorView(
        error: e,
        onRetry: () => ref.invalidate(marketPricesProvider(request)),
      ),
      data: (page) {
        // "Maior preço" = ordem por preço do servidor invertida.
        final rows = sort == _PriceSort.expensive
            ? page.items.reversed.toList()
            : page.items;
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            children: [
              for (final (i, row) in rows.indexed) ...[
                if (i > 0)
                  const Divider(
                      indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                  child: Row(
                    children: [
                      ProductThumb(
                        imageUrl: row.product.imageUrl,
                        size: 40,
                        semanticLabel: row.product.name,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          row.product.name,
                          style: AppTypography.body
                              .copyWith(color: AppColors.ink),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      PriceTag(
                        value: formatMoney(row.price),
                        // A API só diz se é o mais barato; os outros ficam neutros.
                        rank: row.isCheapest
                            ? PriceRank.best
                            : PriceRank.neutral,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _AddToCartButton(onTap: () => onAdd(row.product)),
                    ],
                  ),
                ),
              ],
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Text(l10n.noResultsTitle,
                      style: AppTypography.caption),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Preços de um posto (`GET /markets/{id}/fuel-prices`).
class _FuelPrices extends ConsumerWidget {
  const _FuelPrices({required this.marketId});

  final int marketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prices = ref.watch(marketFuelPricesProvider(marketId));
    return prices.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => AsyncErrorView(
        error: e,
        onRetry: () => ref.invalidate(marketFuelPricesProvider(marketId)),
      ),
      data: (rows) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          children: [
            for (final (i, row) in rows.indexed) ...[
              if (i > 0)
                const Divider(
                    indent: AppSpacing.lg, endIndent: AppSpacing.lg),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(row.fuelType.name,
                          style: AppTypography.body
                              .copyWith(color: AppColors.ink)),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    PriceTag(
                      value: formatMoney(row.price),
                      unit: '/L',
                      // A API só diz se é o mais barato; os outros ficam neutros.
                        rank: row.isCheapest
                            ? PriceRank.best
                            : PriceRank.neutral,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Estabelecimento que deixou de estar disponível (404 da API).
class _UnavailableView extends StatelessWidget {
  const _UnavailableView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront_outlined,
                size: 56, color: AppColors.grey),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.marketUnavailableTitle, style: AppTypography.title),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.marketUnavailableBody,
                style: AppTypography.body, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// Botão circular de adicionar ao carrinho nas linhas de preço.
class _AddToCartButton extends StatelessWidget {
  const _AddToCartButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.tealSoft,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: const SizedBox.square(
          dimension: 36,
          child: Icon(Icons.add_shopping_cart_rounded,
              size: 18, color: AppColors.tealDark),
        ),
      ),
    );
  }
}

/// Bottom sheet de avaliação: 5 estrelas seleccionáveis + submissão.
class _RatingSheet extends StatefulWidget {
  const _RatingSheet({required this.title, required this.sendLabel});

  final String title;
  final String sendLabel;

  @override
  State<_RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends State<_RatingSheet> {
  int _stars = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        // Folha (até 640 dp): margem própria, não a da janela inteira.
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.title,
                style: AppTypography.title, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => setState(() => _stars = i),
                    iconSize: 40,
                    // Nome para leitores de ecrã ("3 estrelas").
                    tooltip: AppLocalizations.of(context).rateStars(i),
                    icon: Icon(
                      i <= _stars
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: i <= _stars
                          ? AppColors.warning
                          : AppColors.grey,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: widget.sendLabel,
              onPressed: _stars == 0
                  ? null
                  : () => Navigator.of(context).pop(_stars),
            ),
          ],
        ),
      ),
    );
  }
}
