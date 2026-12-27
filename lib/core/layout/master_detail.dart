import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'two_pane.dart';
import 'window_class.dart';

/// Mestre-detalhe para um `ShellRoute` (plano adaptativo § 3).
///
/// - Telefone (ou painel estreito demais para dois): só o [master]; com
///   um detalhe aberto, o detalhe (o Navigator do `ShellRoute`) fica por
///   cima, e o mestre continua vivo por baixo.
/// - Ecrã largo: [TwoPane] com o mestre à esquerda e o detalhe — ou o
///   [placeholder], sem detalhe aberto — à direita.
///
/// O mesmo URL serve os dois casos: ao rodar o tablet ou abrir/fechar o
/// dobrável, o detalhe salta de página empilhada para painel e volta. Dar
/// uma `GlobalKey` ao mestre mantém-lhe o estado (scroll, formulários).
class MasterDetail extends StatefulWidget {
  const MasterDetail({
    this.reverse = false,
    super.key,
    required this.master,
    required this.detail,
    required this.detailOpen,
    required this.placeholder,
  });

  /// Detalhe à esquerda e lista à direita.
  final bool reverse;
  final Widget master;
  final Widget detail;
  final bool detailOpen;
  final Widget placeholder;

  @override
  State<MasterDetail> createState() => _MasterDetailState();
}

class _MasterDetailState extends State<MasterDetail> {
  /// O detalhe muda de sítio entre layouts (página por cima do mestre ou
  /// painel ao lado): a chave evita que o Navigator seja reparentado a
  /// cada abrir e fechar.
  final _detailKey = GlobalKey(debugLabel: 'master-detail');

  @override
  Widget build(BuildContext context) {
    final master = widget.master;
    final detail = widget.detail;
    final detailOpen = widget.detailOpen;
    final placeholder = widget.placeholder;
    // O detalhe é o Navigator do `ShellRoute` e fica **sempre** montado,
    // mesmo sem nenhum detalhe aberto: o go_router precisa dele para
    // tratar o botão Voltar do sistema (sem ele rebentava na raiz do
    // separador), e um Navigator que já existe anima a entrada e a saída
    // do detalhe. Fechado, não recebe toques nem foco e não é lido.
    final detailLayer = Positioned.fill(
      key: _detailKey,
      child: DetailSlot(open: detailOpen, child: detail),
    );
    final compact = Stack(children: [master, detailLayer]);
    final layout = widthClassFor(paneWidthOf(context)) == WidthClass.compact
        ? compact
        : TwoPane(
            start: widget.reverse ? Stack(
              children: [
                if (!detailOpen) Positioned.fill(child: placeholder),
                detailLayer,
              ],
            ) : master,
            end: widget.reverse ? master : Stack(
              children: [
                if (!detailOpen) Positioned.fill(child: placeholder),
                detailLayer,
              ],
            ),
            single: compact,
          );
    // Scaffold anfitrião: mestre e detalhe ficam aninhados nele, por isso
    // um SnackBar aparece uma só vez (o ScaffoldMessenger só o mostra nos
    // Scaffolds de topo) e à largura toda.
    return Scaffold(backgroundColor: Colors.transparent, body: layout);
  }
}

/// Lugar do detalhe (o Navigator de um `ShellRoute`) num mestre-detalhe.
/// Mantém-no na árvore quando está fechado, mas inerte: sem toques, sem
/// foco de teclado e fora da leitura de ecrã.
class DetailSlot extends StatelessWidget {
  const DetailSlot({super.key, required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        ignoring: !open,
        child: ExcludeFocus(
          excluding: !open,
          child: ExcludeSemantics(excluding: !open, child: child),
        ),
      );
}

/// Painel de detalhe vazio: ícone, uma frase e (opcional) uma acção.
class DetailPlaceholder extends StatelessWidget {
  const DetailPlaceholder({
    super.key,
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: AppColors.grey),
              const SizedBox(height: AppSpacing.lg),
              Text(message,
                  textAlign: TextAlign.center, style: AppTypography.body),
            ],
          ),
        ),
      ),
    );
  }
}
