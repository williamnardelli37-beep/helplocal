import 'app_spacing.dart';

/// Classes de largura do Material 3, adoptadas tal e qual
/// (`PLANO_DS_ADAPTATIVO.md`). A app nunca detecta marcas nem modelos:
/// só largura, orientação e dobradiça.
enum WidthClass { compact, medium, expanded }

abstract final class AppBreakpoints {
  static const medium = 600.0;
  static const expanded = 840.0;

  /// Ecrã externo do Galaxy Z Fold e Split View 1/3 do iPad.
  static const narrow = 340.0;

  /// A partir daqui a rail mostra rótulos (decisão A5).
  static const railExtended = 1200.0;
}

/// Tokens de layout. Espaçamento e tipografia **não** escalam com o ecrã:
/// muda a margem, o número de colunas, a largura máxima e os painéis.
abstract final class AppLayout {
  /// Largura máxima de listas e formulários em ecrãs largos.
  static const maxContentWidth = 720.0;

  /// Largura máxima de grelhas (mercados, produtos, postos): cabem 3
  /// cartões de [minGridTile].
  static const maxGridWidth = 1120.0;

  /// Um cartão de grelha nunca fica mais estreito do que isto.
  static const minGridTile = 340.0;

  /// Largura máxima dos ecrãs de entrada (login, cadastro, recuperar).
  static const maxAuthWidth = 480.0;

  /// Um painel nunca fica mais estreito do que um telefone.
  static const paneMinWidth = 360.0;

  /// O detalhe fica ligeiramente maior do que a lista.
  static const detailPaneFraction = 0.58;

  static const railWidth = 80.0;
  static const railExtendedWidth = 220.0;

  /// Tamanho de texto do sistema aceite pela app (decisão A7): acima de
  /// 1,3× os cartões de preço deixam de caber.
  static const minTextScale = 0.85;
  static const maxTextScale = 1.3;

  static double screenMargin(WidthClass c) => switch (c) {
    WidthClass.compact => AppSpacing.screen,
    WidthClass.medium => AppSpacing.xxl,
    WidthClass.expanded => AppSpacing.xxxl,
  };

  static int gridColumns(WidthClass c) => switch (c) {
    WidthClass.compact => 1,
    WidthClass.medium => 2,
    WidthClass.expanded => 3,
  };
}
