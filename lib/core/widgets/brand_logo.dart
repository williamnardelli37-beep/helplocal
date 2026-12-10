import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';

/// Marca nominativa "Help🛒Local" desenhada em código.
///
/// Substituto temporário do logo raster da v1 (desenhado para fundo teal);
/// quando a marca entregar a variante para fundo claro, este widget passa
/// a renderizar o asset.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.sora(
      fontSize: size,
      fontWeight: FontWeight.w800,
      letterSpacing: -1,
      height: 1,
    );

    // A marca é uma imagem: não segue o tamanho de texto do sistema e
    // encolhe quando não cabe (ecrã externo do Fold, Split View).
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: MediaQuery.withNoTextScaling(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('Help', style: style.copyWith(color: AppColors.teal)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: size * 0.12),
              child: Icon(
                Icons.shopping_cart_rounded,
                size: size * 0.82,
                color: AppColors.orange,
              ),
            ),
            Text('Local', style: style.copyWith(color: AppColors.ink)),
          ],
        ),
      ),
    );
  }
}
