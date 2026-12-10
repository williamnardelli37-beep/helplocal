import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_layout.dart';
import 'posture.dart';
import 'window_class.dart';

/// Margem lateral de listas e formulários: [AppLayout.screenMargin] da
/// classe e, em ecrãs largos, o que for preciso para o conteúdo não
/// passar de [maxWidth] (fica centrado).
///
/// Usar como `padding` de `ListView`s, para o scroll continuar a ocupar
/// o ecrã inteiro (só o conteúdo é limitado).
EdgeInsets contentPadding(
  BuildContext context, {
  double maxWidth = AppLayout.maxContentWidth,
  double top = 0,
  double bottom = 0,
}) {
  // Largura do painel (sem a rail), não da janela.
  final pane = paneWidthOf(context);
  // Fold meio aberto: a coluna fica toda à esquerda da dobra.
  final hinge = hingeInsetOf(context);
  final width = pane - hinge;
  final margin = AppLayout.screenMargin(widthClassFor(width));
  final side = math.max(margin, (width - maxWidth) / 2);
  return EdgeInsets.fromLTRB(side, top, side + hinge, bottom);
}

/// Quanto do lado direito do painel fica do outro lado de uma dobra
/// vertical — num Fold meio aberto como um livro, ou com uma dobradiça
/// física (com espessura). Um ecrã dobrável aberto e plano é contínuo:
/// aí a coluna pode passar por cima da dobra e isto devolve 0.
double hingeInsetOf(BuildContext context) {
  final posture = postureOf(context);
  final separator = posture.separator;
  if (separator == null || !posture.isVerticalSeparator) return 0;
  final physical = separator.width > 0;
  if (posture.kind != PostureKind.halfOpenedVertical && !physical) return 0;
  final pane = paneWidthOf(context);
  final at = separator.left - paneLeftOf(context);
  if (at <= 0 || at >= pane) return 0;
  return pane - at;
}

/// Conteúdo centrado com largura máxima e a margem da classe — para
/// ecrãs que não são listas.
class ContentWidth extends StatelessWidget {
  const ContentWidth({
    super.key,
    required this.child,
    this.maxWidth = AppLayout.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final hinge = hingeInsetOf(context);
    final margin = AppLayout.screenMargin(
      widthClassFor(paneWidthOf(context) - hinge),
    );
    return Padding(
      padding: EdgeInsets.only(right: hinge),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth + margin * 2),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: margin),
            child: child,
          ),
        ),
      ),
    );
  }
}
