import 'package:flutter/material.dart';

/// Paleta oficial HelpLocal v2.
///
/// Regra de ouro: fundo neutro quente + superfícies brancas + tinta escura.
/// O teal da marca é usado com intenção (navegação, selecção, links),
/// nunca como cor de fundo dominante como na v1.
///
/// Contraste (WCAG AA): cada cor tem um papel — **gráfico** (ícones,
/// bordas, indicadores: 3:1) ou **texto** (4,5:1). Os pares usados na app
/// estão em `test/contrast_test.dart`, que falha se algum descer do mínimo.
abstract final class AppColors {
  // ── Marca ────────────────────────────────────────────────────────────
  /// Só gráficos (logótipo, switch ON, foco, spinner). Nunca texto nem
  /// fundo de texto branco.
  static const teal = Color(0xFF0B9CA1);

  /// Fundo de botões de marca com texto branco.
  static const tealStrong = Color(0xFF0E7C8E);

  /// Texto e ícones teal: links, texto sobre `tealSoft`, navegação activa.
  static const tealDark = Color(0xFF0B6B7D);

  /// Fim dos gradientes teal.
  static const tealDeep = Color(0xFF084F5D);
  static const tealSoft = Color(0xFFDFF3F3);

  /// Só gráficos (carrinho do logótipo, ilustrações). Nunca texto.
  static const orange = Color(0xFFF0965B);

  /// Fundo laranja com texto branco.
  static const orangeStrong = Color(0xFFB65A16);

  /// Texto e ícones sobre `orangeSoft`.
  static const orangeDark = Color(0xFFA34F0A);
  static const orangeDeep = Color(0xFF7F3A0E);
  static const orangeSoft = Color(0xFFFDEBDD);

  // ── Tinta e neutros ──────────────────────────────────────────────────
  static const ink = Color(0xFF15191C); // CTAs, títulos, ícones activos
  static const inkSoft = Color(0xFF454E54); // texto secundário
  static const grey = Color(0xFF646C73); // captions, placeholders, ícones

  /// Só decorativo ou desactivado. Nunca texto informativo.
  static const greyLight = Color(0xFFA2A9AE);
  static const outline = Color(0xFFE4E4E0); // bordas subtis
  static const background = Color(0xFFF4F4F1); // fundo de ecrã (greige)
  static const surface = Color(0xFFFFFFFF); // cartões e campos

  // ── Semânticas de preço (coração do produto) ─────────────────────────
  static const priceBest = Color(0xFF0E7A43); // mais barato
  static const priceBestSoft = Color(0xFFE3F4EA);
  static const priceHigh = Color(0xFFC42B2F); // mais caro
  static const priceHighSoft = Color(0xFFFCE9E9);

  // ── Estados ──────────────────────────────────────────────────────────
  static const success = priceBest;
  static const warning = Color(0xFFFFC93C);

  /// Texto e ícones sobre `warningSoft`.
  static const warningDark = Color(0xFF8F5E00);
  static const warningSoft = Color(0xFFFFF6DC);
  static const error = priceHigh;
}

/// Gradientes dos banners. O título é branco, grande e em negrito: cada
/// cor aguenta pelo menos 3:1 com branco.
abstract final class AppGradients {
  static const promo = [Color(0xFFE0763A), Color(0xFFC75B1F)];
  static const teal = [AppColors.tealStrong, AppColors.tealDeep];
  static const ink = [AppColors.ink, Color(0xFF3D464C)];
  static const rewards = [AppColors.orangeStrong, AppColors.orangeDeep];
}

/// Par de cores para avatares, atalhos e ícones tingidos: [foreground]
/// (texto ou ícone) sobre [background] dá pelo menos 4,5:1.
class AppTint {
  const AppTint(this.foreground, this.background);

  final Color foreground;
  final Color background;
}

/// Tons para dar cor a quem não a tem (iniciais de mercados, atalhos).
///
/// Regra: nunca numa linha de comparação ou de preço — aí a cor pertence
/// ao preço. O laranja fica para promoção e poupança; o âmbar para os
/// avisos; o Combustível é azul.
abstract final class AppTints {
  // ── Categorias (cor fixa, com significado) ──────────────────────────
  static const grocery = AppTint(AppColors.tealDark, AppColors.tealSoft);

  /// Combustível: azul. Não é âmbar (é a cor dos avisos, e a Início
  /// mostra o banner de email nessa cor) nem laranja (promoção).
  static const fuel = AppTint(Color(0xFF3566B2), Color(0xFFE3F0FE));

  // ── Tons sem significado, para as iniciais dos mercados ─────────────
  static const rose = AppTint(Color(0xFFA3446C), Color(0xFFFDE8F0));
  static const olive = AppTint(Color(0xFF6C6B00), Color(0xFFF2F3D9));
  static const purple = AppTint(Color(0xFF7D54A6), Color(0xFFF4ECFE));
  static const magenta = AppTint(Color(0xFF944D8F), Color(0xFFFCE9FA));

  /// Tons que o sorteio por nome pode dar a um mercado. Ficam de fora as
  /// cores de categoria e as vizinhas delas: um supermercado não pode
  /// sair com a cor do Combustível (nem com um índigo que se confunde
  /// com ela), logo abaixo do atalho dessa cor.
  static const avatars = [rose, olive, purple, magenta];

  static const all = [grocery, fuel, ...avatars];

  /// Tom estável para um nome: o mesmo mercado tem sempre a mesma cor,
  /// em qualquer ecrã e em qualquer arranque.
  static AppTint forName(String name) {
    var hash = 0;
    for (final unit in name.trim().toLowerCase().codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return avatars[hash % avatars.length];
  }
}
