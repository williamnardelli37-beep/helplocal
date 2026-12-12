import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/layout/content_width.dart';
import '../../../core/layout/sheet_anchor.dart';
import '../../../core/router/app_router.dart';
import '../../../core/router/navigation_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/async_error_view.dart';
import '../../../core/widgets/result_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cart/application/cart_controller.dart';
import '../application/compare_history_controller.dart';
import '../application/compare_origin.dart';
import '../application/comparison_provider.dart';
import '../domain/comparison.dart';
import '../../shopping/application/shopping_advisor.dart';
import '../../shopping/presentation/shopping_ai_panel.dart';

/// Resultado da comparação (`POST /compare`): mercados ordenados pelo
/// servidor; "você economiza" calculado localmente em centavos.
class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key});

  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> {
  bool _recorded = false;

  /// Regista a comparação no histórico local (uma vez por abertura).
  void _recordHistory(Comparison comparison) {
    // "O melhor" é o do domínio (pelo valor, só entre cabazes completos):
    // sem nenhum cabaz completo não há melhor para registar — o primeiro
    // da lista seria um cabaz incompleto ou, com outra ordenação, só o
    // mais próximo.
    final best = comparison.bestTotal;
    if (_recorded || best == null) return;
    _recorded = true;
    ref
        .read(compareHistoryProvider.notifier)
        .add(
          CompareEntry(
            when: DateTime.now(),
            itemCount: comparison.itemsCount,
            bestMarketId: best.market.id,
            bestTradeName: best.market.tradeName,
            bestTotalCents: best.totalCents,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cart = ref.watch(cartControllerProvider).value ?? const CartState();
    final origin = ref.watch(compareDistanceOriginProvider);
    final selection = cart.selectedItems;

    if (selection.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.compareTitle)),
        body: Center(
          child: Text(l10n.cartEmptyTitle, style: AppTypography.body),
        ),
      );
    }

    final key = CompareItem.keyOf(selection);
    final comparison = ref.watch(comparisonProvider(key));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.compareTitle)),
      body: Column(
        children: [
          const _CompareOriginSelector(),
          Expanded(
            child: comparison.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => AsyncErrorView(
                error: e,
                onRetry: () => ref.invalidate(comparisonProvider(key)),
              ),
              data: (data) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _recordHistory(data),
                );
                final savings = data.savingsCents;
                final ranks = data.ranks;
                final advice = ShoppingAdvisor.analyze(data, origin);

                return ListView(
                  padding: contentPadding(
                    context,
                    top: AppSpacing.screen,
                    bottom: AppSpacing.screen,
                  ),
                  children: [
                    Text(
                      l10n.compareSummary(data.itemsCount, data.totals.length),
                      style: AppTypography.headline.copyWith(fontSize: 20),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (advice.hasRecommendation) ...[
                      ShoppingAiPanel(
                        recommended: true,
                        title: 'A IA encontrou o melhor mercado',
                        message: '${advice.market!.market.tradeName} tem o menor total entre os mercados que oferecem todos os ${data.itemsCount} produtos: ${formatCents(advice.market!.totalCents)}.${advice.distanceKm == null ? '' : ' Fica a aproximadamente ${advice.distanceKm!.toStringAsFixed(1)} km de você.'}${advice.incompleteMarkets > 0 ? ' ${advice.incompleteMarkets} mercado(s) com itens faltando foram desconsiderados para não comparar cestas diferentes.' : ''}',
                        actionLabel: 'Abrir mercado no HelpLocal',
                        onAction: () => context.openMarket(advice.market!.market.id),
                      ),
                    ] else ...[
                      const ShoppingAiPanel(
                        title: 'A IA precisa de uma cesta completa',
                        message: 'Nenhum mercado tem todos os produtos selecionados. Confira os itens faltantes ou ajuste sua cesta antes de escolher onde comprar.',
                      ),
                    ],
                    if (savings > 0) ...[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.priceBestSoft,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.savings_rounded,
                              size: 20,
                              color: AppColors.priceBest,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.youSave(formatCents(savings)),
                                style: AppTypography.bodyStrong.copyWith(
                                  color: AppColors.priceBest,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    for (final (i, total) in data.totals.indexed) ...[
                      ResultCard(
                        name: total.market.tradeName,
                        logoUrl: total.market.logoUrl,
                        distance: _subtitle(l10n, total, origin),
                        price: formatCents(total.totalCents),
                        priceDelta: switch (data.deltaCents(total)) {
                          final diff? => '+${formatCents(diff)}',
                          null => null,
                        },
                        rank: ranks[i],
                        bestLabel: l10n.bestLabel,
                        onTap: () => context.openMarket(total.market.id),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _subtitle(AppLocalizations l10n, MarketTotal total, LatLng? origin) {
    final km = total.market.distanceFrom(origin);
    final where = km == null
        ? total.market.address.display
        : '± ${km.toStringAsFixed(1)} km';
    if (total.isComplete) return where;
    return '$where · ${l10n.missingItemsCount(total.missingItems.length)}';
  }
}

/// "Perto de …": uma linha compacta com a origem actual; o toque abre as
/// opções (origem normal, morada, ponto no mapa). Fica fora do `.when()`
/// para não desaparecer enquanto a comparação recarrega.
class _CompareOriginSelector extends ConsumerWidget {
  const _CompareOriginSelector();

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final initial = ref.read(compareDistanceOriginProvider);
    final point = await context.push<LatLng>(
      AppRoutes.pickLocation,
      extra: initial,
    );
    if (point != null) {
      ref.read(compareOriginProvider.notifier).usePicked(point);
    }
  }

  Future<void> _openOptions(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final choice = ref.read(compareOriginProvider).mode;
    final controller = ref.read(compareOriginProvider.notifier);

    Widget option(
      BuildContext sheet,
      CompareOriginMode mode,
      IconData icon,
      String label,
      VoidCallback onTap,
    ) => ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.tealSoft,
        child: Icon(icon, size: 20, color: AppColors.tealDark),
      ),
      title: Text(
        label,
        style: AppTypography.bodyStrong.copyWith(color: AppColors.ink),
      ),
      trailing: choice == mode
          ? const Icon(Icons.check_rounded, color: AppColors.tealDark)
          : null,
      onTap: () {
        Navigator.of(sheet).pop();
        onTap();
      },
    );

    await showModalBottomSheet<void>(
      context: context,
      anchorPoint: anchorOf(context),

      // Navegador de topo: as metades da dobra são calculadas na janela

      // inteira (o do separador começa depois da rail).
      useRootNavigator: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheet) => SafeArea(
        // Num dobrável meio aberto a folha só tem meio ecrã de altura.
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                // Folha: margem própria, não a da janela inteira.
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0,
                    AppSpacing.screen, AppSpacing.sm),
                child: Text(l10n.compareNear, style: AppTypography.title),
              ),
              option(
                sheet,
                CompareOriginMode.current,
                Icons.my_location_rounded,
                l10n.compareNearCurrent,
                controller.useCurrent,
              ),
              if (ref.read(hasAddressPointProvider))
                option(
                  sheet,
                  CompareOriginMode.address,
                  Icons.home_outlined,
                  l10n.compareNearAddress,
                  controller.useAddress,
                ),
              option(
                sheet,
                CompareOriginMode.picked,
                Icons.map_outlined,
                l10n.pickOnMap,
                () => _pick(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(compareOriginProvider).mode;
    final (icon, label) = switch (mode) {
      CompareOriginMode.current => (
        Icons.my_location_rounded,
        l10n.compareNearCurrent,
      ),
      CompareOriginMode.address => (
        Icons.home_outlined,
        l10n.compareNearAddress,
      ),
      CompareOriginMode.picked => (Icons.map_outlined, l10n.compareNearPicked),
    };

    return Padding(
      padding: contentPadding(context, top: AppSpacing.sm, bottom: 0),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          key: const Key('compare-origin-selector'),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: () => _openOptions(context, ref),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: Icon(icon, size: 18, color: AppColors.tealDark),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: Text(
                    l10n.compareNearShort,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyStrong.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const Icon(Icons.expand_more_rounded, color: AppColors.inkSoft),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
