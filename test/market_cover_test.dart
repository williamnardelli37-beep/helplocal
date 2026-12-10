import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/widgets/market_logo.dart';
import 'package:helplocal_app/core/widgets/market_summary_card.dart';
import 'package:helplocal_app/features/markets/domain/market.dart';

const _cover = 'http://test.local/storage/markets/zaffari-capa.jpg';
const _logo = 'http://test.local/storage/markets/zaffari.png';

Future<void> _pump(WidgetTester tester, {String? cover, String? logo}) =>
    tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MarketSummaryCard(
            name: 'Zaffari',
            address: 'Caxias do Sul - RS',
            coverUrl: cover,
            logoUrl: logo,
          ),
        ),
      ),
    ));

double _coverRatio(WidgetTester tester) =>
    tester.widget<AspectRatio>(find.byType(AspectRatio).first).aspectRatio;

void main() {
  test('o perfil do mercado lê a capa (cover_url, contrato v1.8)', () {
    final market = Market.fromJson({
      'id': 1,
      'name': 'Companhia Zaffari',
      'type': 'market',
      'cover_url': _cover,
      'logo_url': _logo,
    });
    expect(market.coverUrl, _cover);
    expect(market.copyWith(rating: 4).coverUrl, _cover);
  });

  testWidgets('sem capa: faixa com o logótipo ao centro', (tester) async {
    await _pump(tester, logo: _logo);
    expect(_coverRatio(tester), 2.2);
    expect(tester.widget<MarketLogo>(find.byType(MarketLogo)).size, 96);
  });

  testWidgets('com capa: imagem 3:1 e o logótipo num círculo sobre a borda; '
      'se a capa falhar não há erro', (tester) async {
    await _pump(tester, cover: _cover, logo: _logo);
    expect(_coverRatio(tester), 3);
    final logo = find.byType(MarketLogo);
    expect(tester.widget<MarketLogo>(logo).size, lessThan(96));
    // O círculo do logótipo desce abaixo da capa.
    final coverBottom = tester.getRect(find.byType(AspectRatio).first).bottom;
    expect(tester.getRect(logo).bottom, greaterThan(coverBottom));
    // O nome não fica por baixo do logótipo.
    expect(tester.getRect(find.text('Zaffari')).top,
        greaterThanOrEqualTo(tester.getRect(logo).bottom));

    // Nos widget tests a rede devolve 400: fica a faixa suave.
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('com capa e sem logótipo: só a imagem', (tester) async {
    await _pump(tester, cover: _cover);
    expect(_coverRatio(tester), 3);
    expect(find.byType(MarketLogo), findsNothing);
  });
}
