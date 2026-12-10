import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/theme/app_colors.dart';
import 'package:helplocal_app/core/utils/price_rank.dart';
import 'package:helplocal_app/core/widgets/price_tag.dart';

Future<void> _pump(WidgetTester tester, Widget child) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: child))));

Color? _pillColor(WidgetTester tester) => (tester
        .widget<Container>(find.byType(Container).first)
        .decoration! as BoxDecoration)
    .color;

Color? _priceColor(WidgetTester tester) => tester
    .widget<RichText>(find.byType(RichText).first)
    .text
    .style
    ?.color;

void main() {
  group('rankPrices: pelo valor, não pela posição', () {
    test('o mínimo é o melhor, esteja onde estiver; os outros são neutros',
        () {
      expect(rankPrices([599, 529, 610, 571]), [
        PriceRank.neutral,
        PriceRank.best,
        PriceRank.neutral,
        PriceRank.neutral,
      ]);
    });

    test('empate no mínimo: todos os empatados a verde', () {
      expect(rankPrices([529, 610, 529]),
          [PriceRank.best, PriceRank.neutral, PriceRank.best]);
      expect(rankPrices([529, 529, 529]), everyElement(PriceRank.best));
    });

    test('uma só oferta é a melhor; lista vazia não rebenta', () {
      expect(rankPrices([529]), [PriceRank.best]);
      expect(rankPrices([]), isEmpty);
    });

    test('fora da comparação (null) fica neutro e não conta', () {
      // O "mais barato" seria um cabaz incompleto: não é o melhor.
      expect(rankPrices([null, 529, 610]),
          [PriceRank.neutral, PriceRank.best, PriceRank.neutral]);
      expect(rankPrices([null, null]), everyElement(PriceRank.neutral));
    });
  });

  testWidgets('mais barato: pastilha verde sólida com texto branco, sem '
      'diferença', (tester) async {
    await _pump(
      tester,
      const PriceTag(
          value: 'R\$ 5,29', rank: PriceRank.best, delta: '+R\$ 0,10'),
    );
    expect(_pillColor(tester), AppColors.priceBest);
    expect(_priceColor(tester), Colors.white);
    expect(find.text('+R\$ 0,10'), findsNothing);
  });

  testWidgets('restantes: preço em tinta sobre fundo neutro e a diferença a '
      'vermelho por baixo',
      (tester) async {
    await _pump(
      tester,
      const PriceTag(value: 'R\$ 5,71', delta: '+R\$ 0,42'),
    );
    expect(_pillColor(tester), AppColors.background);
    expect(_priceColor(tester), AppColors.ink);
    final delta = tester.widget<Text>(find.text('+R\$ 0,42'));
    expect(delta.style?.color, AppColors.priceHigh);
    expect(
      tester.getRect(find.text('+R\$ 0,42')).top,
      greaterThan(tester.getRect(find.byType(RichText).first).bottom),
    );
  });

  testWidgets('sem diferença conhecida: só a pastilha neutra', (tester) async {
    await _pump(tester, const PriceTag(value: 'R\$ 5,71'));
    expect(_pillColor(tester), AppColors.background);
    expect(find.textContaining('+'), findsNothing);
  });
}
