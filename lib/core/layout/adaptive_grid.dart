import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_layout.dart';
import '../theme/app_spacing.dart';
import 'window_class.dart';

/// Colunas para uma grelha numa largura de conteúdo: as da classe
/// (1/2/3), mas nunca cartões mais estreitos do que
/// [AppLayout.minGridTile].
int gridColumnsFor(double contentWidth, WidthClass widthClass) {
  const gap = AppSpacing.md;
  final fit =
      ((contentWidth + gap) / (AppLayout.minGridTile + gap)).floor();
  return math.max(1, math.min(AppLayout.gridColumns(widthClass), fit));
}

/// Uma linha de grelha dentro de uma lista (`ListView.builder` continua
/// preguiçoso: cada item é uma linha). Os cartões ficam com a mesma
/// largura; a última linha completa-se com espaço vazio. Cada cartão vê a
/// sua largura em [cardWidthOf], para decidir o que mostrar.
class GridRow extends StatelessWidget {
  const GridRow({super.key, required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (columns == 1 && children.length == 1) return children.single;
    const gap = AppSpacing.md;
    return LayoutBuilder(builder: (context, c) {
      final tile = (c.maxWidth - gap * (columns - 1)) / columns;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < columns; i++) ...[
            if (i > 0) const SizedBox(width: gap),
            Expanded(
              child: i < children.length
                  ? CardWidth(width: tile, child: children[i])
                  : const SizedBox.shrink(),
            ),
          ],
        ],
      );
    });
  }
}

/// Divide [count] itens em linhas de [columns].
int gridRowCount(int count, int columns) => (count / columns).ceil();
