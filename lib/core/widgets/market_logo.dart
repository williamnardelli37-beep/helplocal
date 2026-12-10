import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Logótipo de um mercado/posto (`logo_url` do contrato v1.3).
///
/// Sem URL, enquanto carrega ou se a imagem falhar, mostra o [fallback]
/// (inicial ou ícone) — a lista e o mapa nunca ficam com buracos. O
/// logótipo assenta num fundo branco com uma margem interior, porque as
/// marcas costumam vir em fundo branco e o recorte fica limpo.
class MarketLogo extends StatelessWidget {
  const MarketLogo({
    super.key,
    required this.url,
    required this.fallback,
    required this.size,
    this.shape = BoxShape.circle,
    this.borderRadius,
  });

  final String? url;
  final Widget fallback;
  final double size;
  final BoxShape shape;

  /// Só com [BoxShape.rectangle].
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    if (url == null || url.isEmpty) return fallback;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Image.network(
      url,
      fit: BoxFit.contain,
      // Sem nome próprio: quem usa o logótipo dá o nome do mercado (um
      // pin ou uma linha da lista) — senão lia-se só "imagem".
      excludeFromSemantics: true,
      // Descodifica ao tamanho mostrado: dezenas de pins no mapa não
      // enchem a memória com imagens grandes.
      cacheWidth: (size * dpr).round(),
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, sync) => sync || frame != null
          ? Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(size * 0.08),
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: shape,
                borderRadius: shape == BoxShape.rectangle ? borderRadius : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: child,
            )
          : fallback,
      errorBuilder: (context, error, stack) => fallback,
    );
  }
}
