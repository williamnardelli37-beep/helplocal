import 'dart:ui' show DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';

/// Postura de um aparelho dobrável, a partir de `displayFeatures`
/// (Jetpack WindowManager no Android; o iOS ainda não as expõe).
enum PostureKind {
  /// Sem dobradiça, ou dobrável totalmente aberto.
  flat,

  /// Fold meio aberto como um livro: dois painéis lado a lado.
  halfOpenedVertical,

  /// Flip meio aberto ("Flex mode"): metade de cima e metade de baixo.
  halfOpenedHorizontal,
}

class Posture {
  const Posture(this.kind, {this.separator});

  static const flat = Posture(PostureKind.flat);

  final PostureKind kind;

  /// Dobra ou dobradiça em coordenadas da janela (pode ter largura 0).
  /// Existe também com o aparelho aberto e plano: nada interactivo deve
  /// ficar por cima dela.
  final Rect? separator;

  /// A dobra divide o ecrã em esquerda e direita.
  bool get isVerticalSeparator =>
      separator != null && separator!.height >= separator!.width;
}

/// Classifica a postura actual. Ignora recortes de câmara.
Posture postureOf(BuildContext context) {
  for (final f in MediaQuery.displayFeaturesOf(context)) {
    if (f.type != DisplayFeatureType.hinge &&
        f.type != DisplayFeatureType.fold) {
      continue;
    }
    final vertical = f.bounds.height >= f.bounds.width;
    if (f.state == DisplayFeatureState.postureHalfOpened) {
      return Posture(
        vertical
            ? PostureKind.halfOpenedVertical
            : PostureKind.halfOpenedHorizontal,
        separator: f.bounds,
      );
    }
    return Posture(PostureKind.flat, separator: f.bounds);
  }
  return Posture.flat;
}
