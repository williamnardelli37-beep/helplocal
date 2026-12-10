import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/price_rank.dart';

/// Destaque de preço nas listas de comparação.
///
/// Dois estados ([PriceRank], decidido pelo valor e não pela posição):
/// o **mais barato** é o herói — pastilha verde sólida; todos os outros
/// ficam em tinta sobre fundo neutro. A diferença para o mais barato
/// ([delta], ex.: `+R$ 0,42`) aparece por baixo, **a vermelho**: o
/// vermelho diz "quanto a mais", não pinta a lista toda.
class PriceTag extends StatelessWidget {
  const PriceTag({
    super.key,
    required this.value,
    this.unit,
    this.rank = PriceRank.neutral,
    this.large = false,
    this.delta,
  });

  /// Valor já formatado, ex.: `R$ 5,29`.
  final String value;

  /// Sufixo opcional, ex.: `/L`.
  final String? unit;
  final PriceRank rank;
  final bool large;

  /// Diferença para o mais barato, já formatada. Ignorada no mais barato.
  final String? delta;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (rank) {
      PriceRank.best => (AppColors.priceBest, Colors.white),
      PriceRank.neutral => (AppColors.background, AppColors.ink),
    };
    final style = (large ? AppTypography.price : AppTypography.priceSmall)
        .copyWith(color: foreground);

    final pill = Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? AppSpacing.lg : AppSpacing.md,
        vertical: large ? AppSpacing.sm : 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text.rich(
        TextSpan(
          text: value,
          children: [
            if (unit != null)
              TextSpan(
                text: unit,
                style: style.copyWith(
                  fontSize: style.fontSize! * 0.7,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        style: style,
      ),
    );

    final delta = this.delta;
    if (rank == PriceRank.best || delta == null) return pill;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        pill,
        const SizedBox(height: AppSpacing.xs),
        Padding(
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: Text(
            delta,
            style: AppTypography.label
                .copyWith(color: AppColors.priceHigh, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

/// Selo de desconto (ex.: `-5%`) usado sobre imagens de produto.
class DiscountBadge extends StatelessWidget {
  const DiscountBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      // Laranja é a cor da promoção e da poupança.
      decoration: BoxDecoration(
        color: AppColors.orangeStrong,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppTypography.label.copyWith(color: Colors.white, fontSize: 11),
      ),
    );
  }
}
