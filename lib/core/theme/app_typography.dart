import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Sistema tipográfico HelpLocal v2.
///
/// - **Sora** — display, títulos e preços (geométrica, numerais fortes)
/// - **Manrope** — corpo e labels (humanista, óptima legibilidade)
abstract final class AppTypography {
  static TextStyle get display => const TextStyle(fontFamily: 'Urbanist').copyWith(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.15,
        color: AppColors.ink,
      );

  static TextStyle get headline => const TextStyle(fontFamily: 'Urbanist').copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.2,
        color: AppColors.ink,
      );

  static TextStyle get title => const TextStyle(fontFamily: 'Urbanist').copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: AppColors.ink,
      );

  /// Preços — sempre com numerais tabulares para alinhar em listas.
  static TextStyle get price => const TextStyle(fontFamily: 'Urbanist').copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle get priceSmall =>
      price.copyWith(fontSize: 15, fontWeight: FontWeight.w700);

  static TextStyle get body => const TextStyle(fontFamily: 'Urbanist').copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 1.45,
        color: AppColors.inkSoft,
      );

  static TextStyle get bodyStrong => const TextStyle(fontFamily: 'Urbanist').copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: AppColors.ink,
      );

  static TextStyle get caption => const TextStyle(fontFamily: 'Urbanist').copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.grey,
      );

  static TextStyle get label => const TextStyle(fontFamily: 'Urbanist').copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: AppColors.inkSoft,
      );

  static TextStyle get button => const TextStyle(fontFamily: 'Urbanist').copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.2,
      );

  /// TextTheme Material 3 derivado dos estilos acima.
  static TextTheme get textTheme => TextTheme(
        displaySmall: display,
        headlineSmall: headline,
        titleMedium: title,
        bodyLarge: bodyStrong,
        bodyMedium: body,
        bodySmall: caption,
        labelLarge: button,
        labelMedium: label,
      );
}
