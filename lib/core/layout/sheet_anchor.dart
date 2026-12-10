import 'package:flutter/widgets.dart';

/// Centro de [context] no ecrã, para o `anchorPoint` de folhas e diálogos.
///
/// Num dobrável meio aberto (ou com dobradiça física) o Flutter mostra a
/// folha numa só metade; sem âncora escolhe sempre a da esquerda. Com a
/// âncora abre na metade de onde foi pedida — a folha da pesquisa no mapa
/// abre por cima do mapa, a da avaliação por cima do perfil.
Offset? anchorOf(BuildContext? context) {
  final box = context?.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return null;
  return box.localToGlobal(box.size.center(Offset.zero));
}
