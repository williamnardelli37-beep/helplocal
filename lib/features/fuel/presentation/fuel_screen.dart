import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/adaptive_grid.dart';
import '../../../core/layout/content_width.dart';
import '../../../core/layout/window_class.dart';
import '../../../core/router/navigation_ext.dart';
import '../../../core/theme/app_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/price_rank.dart';
import '../../../core/widgets/async_error_view.dart';
import '../../../core/widgets/result_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../map/application/nearby_origin.dart';
import '../application/fuel_providers.dart';

/// Combustível: tipos da API e postos ordenados por preço/L.
class FuelScreen extends ConsumerStatefulWidget {
  const FuelScreen({super.key});

  @override
  ConsumerState<FuelScreen> createState() => _FuelScreenState();
}

class _FuelScreenState extends ConsumerState<FuelScreen> {
  String _slug = 'gasolina_comum';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final types = ref.watch(fuelTypesProvider).value ?? const [];
    final offers = ref.watch(fuelOffersProvider(_slug));
    final origin = ref.watch(exactOriginProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(l10n.shortcutFuel),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding:
                  contentPadding(context, maxWidth: AppLayout.maxGridWidth),
              scrollDirection: Axis.horizontal,
              itemCount: types.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, i) {
                final fuel = types[i];
                return ChoiceChip(
                  label: Text(fuel.name),
                  selected: _slug == fuel.slug,
                  onSelected: (_) => setState(() => _slug = fuel.slug),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: offers.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => AsyncErrorView(
                error: e,
                onRetry: () => ref.invalidate(fuelOffersProvider(_slug)),
              ),
              data: (ranked) {
                final padding = contentPadding(context,
                    bottom: AppSpacing.xxl, maxWidth: AppLayout.maxGridWidth);
                final pane = paneWidthOf(context);
                final columns = gridColumnsFor(
                    pane - padding.horizontal, widthClassFor(pane));

                // Melhor e pior pelo valor, não pela posição: a cor continua
                // certa se a lista passar a vir ordenada por distância.
                final prices = [for (final o in ranked) o.priceCents];
                final ranks = rankPrices(prices);
                final cheapest = prices.isEmpty
                    ? 0
                    : prices.reduce((a, b) => a < b ? a : b);

                Widget card(int i) {
                  final offer = ranked[i];
                  final km = offer.market.distanceFrom(origin);
                  final diff = offer.priceCents - cheapest;
                  return ResultCard(
                    name: offer.market.tradeName,
                    logoUrl: offer.market.logoUrl,
                    distance: km == null
                        ? offer.market.address.display
                        : '± ${km.toStringAsFixed(1)} km',
                    price: formatMoney(offer.price),
                    priceUnit: '/L',
                    priceDelta: diff > 0 ? '+${formatCents(diff)}' : null,
                    rank: ranks[i],
                    bestLabel: l10n.bestLabel,
                    onTap: () => context.openMarket(offer.market.id),
                  );
                }

                // Ranking lido da esquerda para a direita, linha a linha.
                return ListView.separated(
                  padding: padding,
                  itemCount: gridRowCount(ranked.length, columns),
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, row) => GridRow(
                    columns: columns,
                    children: [
                      for (var i = row * columns;
                          i < (row + 1) * columns && i < ranked.length;
                          i++)
                        card(i),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
