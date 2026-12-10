import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/theme/app_colors.dart';
import 'package:helplocal_app/features/notifications/domain/notification_catalog.dart';

/// Contraste WCAG 2.x entre duas cores opacas (1 a 21).
double contrast(Color a, Color b) {
  double channel(double c) =>
      c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  double luminance(Color c) =>
      0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  final la = luminance(a), lb = luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

const _white = Color(0xFFFFFFFF);

/// Texto normal: mínimo 4,5:1 (WCAG AA). (frente, fundo, onde se usa)
const _text = <(Color, Color, String)>[
  (AppColors.ink, AppColors.background, 'títulos no fundo'),
  (AppColors.ink, AppColors.surface, 'títulos em cartões'),
  (AppColors.inkSoft, AppColors.background, 'corpo no fundo'),
  (AppColors.inkSoft, AppColors.surface, 'corpo em cartões'),
  (AppColors.grey, AppColors.background, 'captions e títulos de secção'),
  (AppColors.grey, AppColors.surface, 'captions em cartões'),
  (AppColors.tealDark, AppColors.background, 'links: TextButton e OutlinedButton'),
  (AppColors.tealDark, AppColors.surface, 'links em cartões'),
  (AppColors.tealDark, AppColors.tealSoft, 'botão tonal, iniciais'),
  (_white, AppColors.tealStrong, 'botão de marca (ADICIONAR)'),
  (_white, AppColors.ink, 'CTA principal, snackbar'),
  (AppColors.priceBest, AppColors.priceBestSoft, 'faixa de poupança, frescura'),
  (AppColors.priceBest, AppColors.surface, '"desde R\$", MAIS BARATO'),
  (AppColors.priceBest, AppColors.background, 'poupança no fundo'),
  (_white, AppColors.priceBest, 'pastilha do mais barato, pin seleccionado'),
  (AppColors.priceHigh, AppColors.priceHighSoft, 'ícone do tipo de notificação "danger"'),
  (AppColors.ink, AppColors.background, 'pastilha dos preços do meio'),
  (AppColors.priceHigh, AppColors.surface, 'diferença para o mais barato'),
  (AppColors.error, AppColors.surface, 'erro de campo'),
  (AppColors.error, AppColors.background, 'acção destrutiva'),
  (_white, AppColors.error, 'contadores da navegação, apagar'),
  (_white, AppColors.orangeStrong, 'selo de promoção'),
  (AppColors.warningDark, AppColors.warningSoft, 'aviso suave'),
  (AppColors.inkSoft, AppColors.warningSoft, 'banner de email'),
  (AppColors.ink, AppColors.warning, 'aviso cheio'),
];

/// Texto grande (≥ 18,66 px em negrito) e gráficos: mínimo 3:1.
final _large = <(Color, Color, String)>[
  (AppColors.teal, AppColors.surface, 'foco de campo, switch ON'),
  (AppColors.teal, AppColors.background, '"Help" do logótipo, spinner'),
  (AppColors.tealDark, AppColors.background, 'borda do chip seleccionado'),
  (AppColors.grey, AppColors.surface, 'switch desligado'),
  (AppColors.grey, AppColors.background, 'switch desligado no fundo'),
  for (final c in AppGradients.promo) (_white, c, 'banner de ofertas'),
  for (final c in AppGradients.teal) (_white, c, 'banner teal'),
  for (final c in AppGradients.ink) (_white, c, 'banner escuro'),
  for (final c in AppGradients.rewards) (_white, c, 'banner de recompensas'),
];

/// Abaixo de 3:1 **por decisão** (ver "Excepções de contraste" no
/// `DESIGN_SYSTEM.md`). (frente, fundo, onde, contraste registado)
///
/// Não é uma lista para ir crescendo: um par novo abaixo do mínimo
/// precisa de decisão do PO e de entrada no documento.
const _exceptions = <(Color, Color, String, double)>[
  (AppColors.warning, AppColors.surface,
      'estrelas (a nota vem em texto ao lado)', 1.54),
  (AppColors.warning, AppColors.background,
      'estrelas ao avaliar: o estado lê-se pela forma (cheia / em contorno)',
      1.39),
  (AppColors.outline, AppColors.surface,
      'borda de campo (rótulo + fundo; foco e erro têm cor própria)', 1.27),
  (AppColors.outline, AppColors.background,
      'borda de cartão (só separa superfícies)', 1.16),
];

String _hex(Color c) =>
    '#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

void main() {
  test('fórmula: preto sobre branco dá 21:1', () {
    expect(contrast(const Color(0xFF000000), _white), closeTo(21, 0.01));
    expect(contrast(_white, _white), closeTo(1, 0.01));
  });

  test('texto normal: todos os pares com pelo menos 4,5:1', () {
    for (final (fg, bg, where) in _text) {
      expect(contrast(fg, bg), greaterThanOrEqualTo(4.5),
          reason: '$where: ${_hex(fg)} sobre ${_hex(bg)}');
    }
  });

  test('texto grande e gráficos: todos os pares com pelo menos 3:1', () {
    for (final (fg, bg, where) in _large) {
      expect(contrast(fg, bg), greaterThanOrEqualTo(3),
          reason: '$where: ${_hex(fg)} sobre ${_hex(bg)}');
    }
  });

  test('excepções registadas: são estas quatro e nenhuma piorou', () {
    expect(_exceptions, hasLength(4));
    for (final (fg, bg, where, recorded) in _exceptions) {
      final actual = contrast(fg, bg);
      expect(actual, lessThan(3), reason: '$where já cumpre: sai da lista');
      expect(actual, closeTo(recorded, 0.01),
          reason: '$where: ${_hex(fg)} sobre ${_hex(bg)} mudou — rever a '
              'decisão no DESIGN_SYSTEM.md');
    }
    // O que compensa cada excepção cumpre o mínimo.
    expect(contrast(AppColors.ink, AppColors.surface),
        greaterThanOrEqualTo(4.5), reason: 'a nota ao lado das estrelas');
    expect(contrast(AppColors.teal, AppColors.surface),
        greaterThanOrEqualTo(3), reason: 'foco do campo');
    expect(contrast(AppColors.error, AppColors.surface),
        greaterThanOrEqualTo(3), reason: 'erro do campo');
  });

  test('o azul do Combustível não tem vizinhos no sorteio das iniciais', () {
    double hue(Color c) => HSLColor.fromColor(c).hue;
    final fuel = hue(AppTints.fuel.foreground);
    for (final tint in AppTints.avatars) {
      final d = (hue(tint.foreground) - fuel).abs();
      expect(d > 180 ? 360 - d : d, greaterThan(40),
          reason: '${_hex(tint.foreground)} confunde-se com o azul');
    }
  });

  test('tipos de notificação: ícone e etiqueta com pelo menos 4,5:1', () {
    for (final tone in NotificationCatalog.tones) {
      // Ícone sobre o fundo suave do avatar.
      expect(contrast(tone.foreground, tone.background),
          greaterThanOrEqualTo(4.5),
          reason: '${_hex(tone.foreground)} sobre ${_hex(tone.background)}');
      // Etiqueta do tipo sobre o cartão branco.
      expect(contrast(tone.foreground, AppColors.surface),
          greaterThanOrEqualTo(4.5),
          reason: '${_hex(tone.foreground)} sobre branco');
    }
  });

  test('tons (avatares, atalhos): texto sobre o fundo com pelo menos 4,5:1',
      () {
    for (final tint in AppTints.all) {
      expect(contrast(tint.foreground, tint.background),
          greaterThanOrEqualTo(4.5),
          reason: '${_hex(tint.foreground)} sobre ${_hex(tint.background)}');
      // O ícone do atalho fica num quadrado branco.
      expect(contrast(tint.foreground, AppColors.surface),
          greaterThanOrEqualTo(4.5));
      // O rótulo do atalho é tinta sobre o fundo tingido.
      expect(contrast(AppColors.ink, tint.background),
          greaterThanOrEqualTo(4.5));
    }
  });

  test('o sorteio por nome nunca dá a um mercado uma cor de categoria', () {
    const names = [
      'Zaffari', 'Andreazza', 'Nacional', 'Carrefour', 'Stok Center',
      'Multi Mercados', 'Super Crisan', 'Sam\'s Club', 'Big', 'Atacadão',
      'Assaí', 'Rissul', 'Unidasul', 'Asun', 'Bourbon', 'Maxxi',
    ];
    for (final name in names) {
      final tint = AppTints.forName(name);
      expect(tint, isNot(same(AppTints.fuel)), reason: name);
      expect(tint, isNot(same(AppTints.grocery)), reason: name);
      expect(AppTints.avatars, contains(tint));
    }
  });

  test('o mesmo nome tem sempre o mesmo tom', () {
    expect(AppTints.forName('Zaffari'), same(AppTints.forName(' zaffari ')));
    final used = {
      for (final n in ['Zaffari', 'Carrefour', 'Andreazza', 'Stok Center',
          'Multi Mercados', 'Super Crisan', 'Sam\'s Club'])
        AppTints.forName(n),
    };
    expect(used.length, greaterThan(3), reason: 'os mercados não ficam todos '
        'da mesma cor');
  });

  test('crachá do push: glifo branco sobre a cor do tipo com pelo menos 3:1',
      () {
    for (final color in NotificationCatalog.accentColors) {
      expect(contrast(_white, color), greaterThanOrEqualTo(3),
          reason: 'branco sobre ${_hex(color)}');
    }
  });

  test('cores só decorativas não servem de texto', () {
    // Se um dia passarem a 4,5:1 podem mudar de papel; até lá ficam fora
    // de qualquer estilo de texto.
    expect(contrast(AppColors.greyLight, AppColors.surface), lessThan(4.5));
    expect(contrast(AppColors.orange, AppColors.surface), lessThan(4.5));
    expect(contrast(AppColors.teal, AppColors.surface), lessThan(4.5));
  });
}
