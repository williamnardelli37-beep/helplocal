import 'package:flutter/widgets.dart';

import '../theme/app_layout.dart';

export '../theme/app_layout.dart' show WidthClass;

/// Classe de uma largura (janela ou painel).
WidthClass widthClassFor(double width) {
  if (width >= AppBreakpoints.expanded) return WidthClass.expanded;
  if (width >= AppBreakpoints.medium) return WidthClass.medium;
  return WidthClass.compact;
}

/// Leitura do tamanho da **janela**. Dentro de um `TwoPane` o painel é
/// mais estreito do que a janela: aí os ecrãs devem usar um
/// `LayoutBuilder` e [widthClassFor] com a largura do painel.
extension WindowClassX on BuildContext {
  WidthClass get widthClass => widthClassFor(MediaQuery.sizeOf(this).width);

  bool get isCompact => widthClass == WidthClass.compact;

  /// Ecrã externo do Fold, Split View 1/3: mais estreito do que um
  /// telefone normal.
  bool get isNarrow => MediaQuery.sizeOf(this).width < AppBreakpoints.narrow;
}

/// Largura de um painel de [TwoPane], publicada para os descendentes.
class PaneWidth extends InheritedWidget {
  const PaneWidth({
    super.key,
    required this.width,
    this.left = 0,
    required super.child,
  });

  final double width;

  /// Onde o painel começa na janela (x). Serve para saber se a dobra
  /// passa por dentro dele.
  final double left;

  @override
  bool updateShouldNotify(PaneWidth old) =>
      old.width != width || old.left != left;
}

/// Largura disponível para o conteúdo: a do painel quando há dois, senão
/// a da janela. Não usa `LayoutBuilder`, por isso funciona dentro de
/// medições intrínsecas (`IntrinsicHeight`, tabelas).
double paneWidthOf(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<PaneWidth>()?.width ??
    MediaQuery.sizeOf(context).width;

/// Largura de um cartão numa grelha ([GridRow] publica-a).
class CardWidth extends InheritedWidget {
  const CardWidth({super.key, required this.width, required super.child});

  final double width;

  @override
  bool updateShouldNotify(CardWidth old) => old.width != width;
}

/// Largura disponível para um cartão: a da célula da grelha, ou a do
/// painel menos as margens laterais (cartão em lista).
double cardWidthOf(BuildContext context) {
  final cell = context.dependOnInheritedWidgetOfExactType<CardWidth>();
  if (cell != null) return cell.width;
  final pane = paneWidthOf(context);
  return pane - 2 * AppLayout.screenMargin(widthClassFor(pane));
}

/// Onde começa (x, na janela) o painel em que o widget está.
double paneLeftOf(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<PaneWidth>()?.left ?? 0;
