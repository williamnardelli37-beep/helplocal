import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Escala de espaçamento em grelha de 4pt.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Margem lateral padrão de todos os ecrãs.
  static const double screen = 20;
}

/// Raios de canto. Cartões grandes usam [lg]/[xl]; acções usam [pill].
abstract final class AppRadius {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

/// Sombras suaves — profundidade sem peso visual.
abstract final class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0A15191C), blurRadius: 20, offset: Offset(0, 6)),
  ];

  static const floating = [
    BoxShadow(color: Color(0x1F15191C), blurRadius: 28, offset: Offset(0, 10)),
  ];
}

/// Duração e curvas padrão para micro-interacções.
abstract final class AppMotion {
  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 250);
  static const curve = Curves.easeOutCubic;
}

/// Atalhos de decoração usados por vários widgets.
abstract final class AppDecorations {
  static BoxDecoration card = BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(AppRadius.lg),
    boxShadow: AppShadows.card,
  );
}
