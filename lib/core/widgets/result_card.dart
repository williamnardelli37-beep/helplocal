import 'package:flutter/material.dart';

import '../layout/window_class.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'market_logo.dart';
import '../utils/price_rank.dart';
import 'price_tag.dart';

/// Cartão de resultado de comparação (mercado ou posto).
///
/// Substitui as linhas zebradas da v1 por cartões com respiro,
/// logo em contentor neutro e preço em pastilha semântica.
class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.name,
    required this.distance,
    required this.price,
    this.priceUnit,
    this.priceDelta,
    this.rank = PriceRank.neutral,
    this.bestLabel = 'MAIS BARATO',
    this.logoUrl,
    this.onTap,
  });

  final String name;
  final String distance;

  /// Preço já formatado, ex.: `R$ 394,80`.
  final String price;
  final String? priceUnit;

  /// Diferença para o mais barato, ex.: `+R\$ 0,42` (só nos restantes).
  final String? priceDelta;
  /// Lugar do preço entre os comparados (pelo valor, não pela posição).
  final PriceRank rank;

  bool get best => rank == PriceRank.best;

  /// Texto do selo do vencedor (i18n injectado por quem usa).
  final String bestLabel;

  /// Logótipo do estabelecimento; na ausência (ou se falhar) mostra a
  /// inicial.
  final String? logoUrl;
  final VoidCallback? onTap;

  /// Abaixo desta largura de cartão (ecrã externo do Fold, Split View) o
  /// avatar sai para dar lugar ao nome e ao preço.
  static const _avatarMinCard = 320.0;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: best
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.priceBest, width: 1.4),
                )
              : null,
          child: Row(
            children: [
              // Cartão estreito (ecrã externo do Fold, Split View): o preço
              // e o nome têm prioridade sobre o avatar.
              if (cardWidthOf(context) >= _avatarMinCard) ...[
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: MarketLogo(
                    url: logoUrl,
                    size: 52,
                    shape: BoxShape.rectangle,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    fallback: Text(
                      name.isEmpty ? '?' : name[0].toUpperCase(),
                      style: AppTypography.title.copyWith(
                        color: AppColors.tealDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTypography.bodyStrong,
                      // Duas linhas: o nome é o que distingue os resultados.
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    // Quebra para a linha seguinte em vez de transbordar.
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.near_me_rounded,
                              size: 14,
                              color: AppColors.grey,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                distance,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption,
                              ),
                            ),
                          ],
                        ),
                        if (best)
                          Text(
                            bestLabel,
                            style: AppTypography.label.copyWith(
                              color: AppColors.priceBest,
                              fontSize: 10,
                              letterSpacing: 0.6,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              PriceTag(
                value: price,
                unit: priceUnit,
                rank: rank,
                delta: priceDelta,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
