import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'app_router.dart';

/// Abrir detalhes passa sempre por aqui (regra 4 do plano adaptativo):
/// quando um par ganha mestre-detalhe só muda este ficheiro.
extension DetailNavigation on BuildContext {
  /// Perfil de um mercado/posto em ecrã inteiro (Início, Pesquisa,
  /// Compras, Combustível).
  Future<void> openMarket(int id) => push(AppRoutes.marketProfile(id));

  /// Abre o detalhe [path] de um mestre-detalhe (comparação, permissões,
  /// meus dados, perfil de um mercado em Locais…).
  ///
  /// Há sempre **um só** detalhe por mestre: o mesmo caminho não faz nada
  /// (tocar três vezes em COMPARAR não empilha três ecrãs) e outro
  /// detalhe do mesmo mestre substitui o que está aberto (com dois
  /// painéis, escolher outra linha troca o painel em vez de empilhar).
  void openDetail(String path) {
    final router = GoRouter.of(this);
    final current = router.state.uri.path;
    if (current == path) return;
    final master = AppRoutes.masterOf(path);
    final replacing = master != null && AppRoutes.masterOf(current) == master;
    if (replacing) {
      router.pushReplacement(path);
    } else {
      router.push(path);
    }
  }

  /// Perfil aberto a partir de Locais: em ecrãs largos fica no painel da
  /// lista e o mapa mantém-se; em telefones abre por cima do mapa.
  void openPlacesMarket(int id) => openDetail(AppRoutes.placesMarket(id));

  /// Fecha um mestre-detalhe aberto por cima da app (o Perfil): o detalhe,
  /// se houver um, e depois o próprio mestre.
  void closeMaster(String master) {
    final router = GoRouter.of(this);
    bool inside() {
      final path = router.state.uri.path;
      return path == master || AppRoutes.masterOf(path) == master;
    }

    final hadDetail = AppRoutes.masterOf(router.state.uri.path) == master;
    // Aberto por link, o mestre é a raiz: não há para onde voltar, vai-se
    // para a Início.
    if (inside() && !router.canPop()) {
      router.go(AppRoutes.home);
      return;
    }
    if (inside() && router.canPop()) router.pop();
    // O detalhe saiu neste frame; o mestre sai no seguinte (dois `pop`
    // seguidos no mesmo frame completavam a mesma rota duas vezes).
    if (hadDetail) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (inside() && router.canPop()) router.pop();
      });
    }
  }
}
