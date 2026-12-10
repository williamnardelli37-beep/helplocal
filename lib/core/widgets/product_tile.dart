import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../layout/window_class.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_button.dart';
import 'quantity_stepper.dart';

/// Miniatura de produto — `image_url` da API quando existe; ícone de
/// fallback quando é nulo ou a imagem falha a carregar.
class ProductThumb extends StatelessWidget {
  const ProductThumb({
    super.key,
    this.imageUrl,
    this.size = 64,
    this.semanticLabel,
  });

  final String? imageUrl;
  final double size;

  /// Nome do produto para leitores de ecrã.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    // Descodifica à largura da miniatura, não à da imagem original. Só
    // `cacheWidth`: a altura acompanha a proporção (com os dois, o
    // ResizeImage forçava um quadrado e distorcia a arte).
    final cachePx = (size * MediaQuery.devicePixelRatioOf(context)).round();
    final placeholder = Icon(Icons.shopping_basket_outlined,
        color: AppColors.grey, size: size * 0.4);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: url == null || url.isEmpty
          ? placeholder
          : Image.network(
              url,
              fit: BoxFit.cover,
              cacheWidth: cachePx,
              semanticLabel: semanticLabel,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : placeholder,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

/// Item de resultado de pesquisa de produtos (ecrã "Feijão preto 1kg" do PDF):
/// imagem + nome + stepper + ADICIONAR.
class ProductTile extends StatelessWidget {
  const ProductTile({
    super.key,
    required this.name,
    required this.quantity,
    required this.onQuantityChanged,
    required this.onAdd,
    this.caption,
    this.imageUrl,
  });

  final String name;

  /// Linha auxiliar sob o nome (ex.: `desde R$ 4,50`).
  final String? caption;
  /// Abaixo desta largura de cartão o ADICIONAR vai para baixo do stepper.
  static const _stackBelowCard = 340.0;

  final int quantity;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onAdd;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppDecorations.card,
      child: Row(
        children: [
          ProductThumb(imageUrl: imageUrl, semanticLabel: name),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTypography.bodyStrong,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (caption != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    caption!,
                    style: AppTypography.caption
                        .copyWith(color: AppColors.priceBest),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Builder(builder: (context) {
                  final stepper = QuantityStepper(
                      value: quantity, onChanged: onQuantityChanged);
                  final add = AppButton(
                    label: 'ADICIONAR',
                    variant: AppButtonVariant.brand,
                    dense: true,
                    onPressed: onAdd,
                  );
                  // Ecrã externo do Fold, Split View, telefones de 360:
                  // um por linha.
                  if (cardWidthOf(context) < _stackBelowCard) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        stepper,
                        const SizedBox(height: AppSpacing.sm),
                        add,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      stepper,
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: add),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Item do carrinho: checkbox de inclusão na comparação + stepper +
/// swipe-to-delete vermelho (padrão herdado da v1, refinado).
class CartItemTile extends StatelessWidget {
  const CartItemTile({
    super.key,
    required this.name,
    required this.quantity,
    required this.selected,
    required this.onSelectedChanged,
    required this.onQuantityChanged,
    required this.onDelete,
    this.imageUrl,
  });

  final String name;
  final int quantity;
  final bool selected;
  final ValueChanged<bool> onSelectedChanged;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onDelete;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Slidable(
        key: ValueKey(name),
        endActionPane: ActionPane(
          motion: const ScrollMotion(),
          extentRatio: 0.28,
          children: [
            SlidableAction(
              onPressed: (_) => onDelete(),
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              icon: Icons.delete_outline_rounded,
              label: 'Apagar',
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          color: AppColors.surface,
          child: Row(
            children: [
              Checkbox(
                value: selected,
                onChanged: (v) => onSelectedChanged(v ?? false),
                activeColor: AppColors.teal,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6)),
              ),
              ProductThumb(imageUrl: imageUrl, size: 52, semanticLabel: name),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  name,
                  style: AppTypography.bodyStrong,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              QuantityStepper(value: quantity, onChanged: onQuantityChanged),
            ],
          ),
        ),
      ),
    );
  }
}
