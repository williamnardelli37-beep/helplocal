import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_layout.dart';
import 'posture.dart';
import 'window_class.dart';

/// Dois painéis lado a lado (ou em cima e em baixo, no Flex mode).
///
/// Com uma dobra vertical, divide **exactamente** na dobra e deixa a
/// largura da dobradiça vazia; sem dobra, divide por
/// [AppLayout.detailPaneFraction]. Se algum painel ficasse mais estreito
/// do que [AppLayout.paneMinWidth], mostra só [single] (por omissão
/// [start]).
///
/// As dobras vêm em coordenadas da janela: o widget mede a sua posição
/// no ecrã depois de cada frame (no 1.º frame assume que acaba no canto
/// inferior direito da janela — o caso normal, com a rail à esquerda).
class TwoPane extends StatefulWidget {
  const TwoPane({
    super.key,
    required this.start,
    required this.end,
    this.single,
    this.hingeAware = true,
    this.minPaneWidth = AppLayout.paneMinWidth,
  }) : vertical = false;

  /// Flex mode: [start] em cima, [end] em baixo, separados pela dobra
  /// horizontal (ou a meio, sem dobra).
  const TwoPane.vertical({
    super.key,
    required Widget top,
    required Widget bottom,
    this.single,
    this.hingeAware = true,
  }) : start = top,
       end = bottom,
       vertical = true,
       minPaneWidth = 0;

  final Widget start;
  final Widget end;
  final Widget? single;
  final bool hingeAware;
  final bool vertical;

  /// Abaixo disto em qualquer painel mostra só [single]. Por omissão o de
  /// um telefone; ecrãs com uma lista estreita (Locais) podem baixar.
  final double minPaneWidth;

  @override
  State<TwoPane> createState() => _TwoPaneState();
}

class _TwoPaneState extends State<TwoPane> {
  static const _foldedMinPane = 240.0;

  /// Canto superior esquerdo do widget na janela, medido no fim do frame.
  Offset? _origin;

  void _measure(Duration _) {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final origin = box.localToGlobal(Offset.zero);
    if (origin != _origin) setState(() => _origin = origin);
  }

  @override
  Widget build(BuildContext context) {
    final vertical = widget.vertical;
    final start = widget.start;
    final end = widget.end;
    final single = widget.single;
    final minPaneWidth = widget.minPaneWidth;
    final window = MediaQuery.sizeOf(context);
    final posture = postureOf(context);
    final separator = widget.hingeAware ? posture.separator : null;
    // Meio dobrado, a divisão é física: aceita painéis mais estreitos do
    // que um telefone em vez de pôr conteúdo por cima da dobra.
    final folded = posture.kind != PostureKind.flat;
    // Só interessa a posição quando há uma dobra para alinhar.
    if (separator != null) {
      WidgetsBinding.instance.addPostFrameCallback(_measure);
    }

    return LayoutBuilder(
      builder: (context, c) {
        final total = vertical ? c.maxHeight : c.maxWidth;
        // Origem do widget na janela, no eixo da divisão.
        final measured = _origin;
        final origin = measured != null
            ? (vertical ? measured.dy : measured.dx)
            : vertical
                ? window.height - c.maxHeight
                : window.width - c.maxWidth;

        double firstSize;
        double gap = 0;
        final splitsHere =
            separator != null &&
            (vertical
                ? separator.width > separator.height
                : separator.height >= separator.width);
        if (splitsHere) {
          final from = (vertical ? separator.top : separator.left) - origin;
          gap = vertical ? separator.height : separator.width;
          firstSize = from;
        } else {
          firstSize = vertical
              ? total / 2
              : total * (1 - AppLayout.detailPaneFraction);
        }
        final secondSize = total - firstSize - gap;

        // No Flex mode cada metade pode ser baixa; o mínimo só vale na
        // divisão lado a lado.
        final min = splitsHere && folded
            ? math.min(minPaneWidth, _foldedMinPane)
            : minPaneWidth;
        if (firstSize < min ||
            secondSize < min ||
            firstSize <= 0 ||
            secondSize <= 0) {
          return single ?? start;
        }

        final firstChild = vertical
          ? start
          : PaneWidth(width: firstSize, left: origin, child: start);
      final secondChild = vertical
          ? end
          : PaneWidth(
              width: secondSize,
              left: origin + firstSize + gap,
              child: end,
            );
      // Cada painel é um contentor próprio na árvore de acessibilidade:
      // sem isto o leitor de ecrã pode saltar um deles ou misturá-los.
      final children = [
        SizedBox(
          width: vertical ? null : firstSize,
          height: vertical ? firstSize : null,
          child: Semantics(container: true, child: firstChild),
        ),
        if (gap > 0)
          SizedBox(
            width: vertical ? null : gap,
            height: vertical ? gap : null,
            child: const ColoredBox(color: AppColors.background),
          ),
        Expanded(child: Semantics(container: true, child: secondChild)),
      ];
      return vertical
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              );
      },
    );
  }
}
