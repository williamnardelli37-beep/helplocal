import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/theme/app_colors.dart';
import 'package:helplocal_app/core/widgets/market_logo.dart';

import 'test_utils.dart';

/// Cor na Início (revisão a posteriori, grupo 3).
void main() {
  Color? cardColorOf(WidgetTester tester, String label) => tester
      .widget<Material>(find
          .ancestor(of: find.text(label), matching: find.byType(Material))
          .first)
      .color;

  testWidgets('atalhos: Produtos em teal e Combustível em azul (não âmbar '
      'nem laranja)', (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);
    expect(cardColorOf(tester, 'Produtos'), AppTints.grocery.background);
    expect(cardColorOf(tester, 'Combustível'), AppTints.fuel.background);
    expect(AppTints.fuel.background, isNot(AppColors.warningSoft));
    expect(AppTints.fuel.background, isNot(AppColors.orangeSoft));
  });

  testWidgets('mercados perto: o fundo de cada inicial é o tom sorteado '
      'pelo nome, nunca a cor de uma categoria', (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);
    // O quadrado da inicial é o `Container` que envolve o `MarketLogo`.
    final logos = find.byType(MarketLogo);
    expect(logos, findsWidgets, reason: 'há mercados à vista na Início');

    final avatarBackgrounds = {for (final t in AppTints.avatars) t.background};
    final seen = <Color?>[];
    for (final logo in logos.evaluate()) {
      final box = tester.widget<Container>(find
          .ancestor(
              of: find.byElementPredicate((e) => e == logo),
              matching: find.byType(Container))
          .first);
      final color = (box.decoration! as BoxDecoration).color;
      seen.add(color);
      // Todos, sem filtrar antes: um fundo fora do sorteio falha aqui.
      expect(avatarBackgrounds, contains(color));
      expect(color, isNot(AppTints.fuel.background));
      expect(color, isNot(AppTints.grocery.background));

      // E é o tom do nome deste mercado (o mesmo em qualquer ecrã).
      final card = find.ancestor(
          of: find.byElementPredicate((e) => e == logo),
          matching: find.byType(InkWell));
      final name = tester
          .widget<Text>(find
              .descendant(of: card.first, matching: find.byType(Text))
              .at(1))
          .data!;
      expect(color, AppTints.forName(name).background, reason: name);
    }
    expect(seen, isNotEmpty);
  });
}
