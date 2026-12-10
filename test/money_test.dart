import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/utils/price_rank.dart';
import 'package:helplocal_app/core/utils/money.dart';
import 'package:helplocal_app/features/auth/domain/user.dart';
import 'package:helplocal_app/features/compare/domain/comparison.dart';
import 'package:helplocal_app/features/markets/domain/market.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('moneyToCents lê a string canónica sem passar por double', () {
    expect(moneyToCents('4.89'), 489);
    expect(moneyToCents('24.74'), 2474);
    expect(moneyToCents('0.10'), 10);
    expect(moneyToCents('82'), 8200);
    expect(moneyToCents('1,5'), 150);
    expect(moneyToCents(null), 0);
    expect(moneyToCents('-3.05'), -305);
  });

  test('centsToMoney e formatCents são o inverso', () {
    expect(centsToMoney(489), '4.89');
    expect(centsToMoney(8200), '82.00');
    expect(centsToMoney(5), '0.05');
    expect(formatCents(489), 'R\$ 4,89');
    expect(formatMoney('82.15'), 'R\$ 82,15');
  });

  test('somas locais em centavos não acumulam erro de vírgula flutuante',
      () {
    // 0.1 + 0.2 em double dá 0.30000000000000004.
    final total = moneyToCents('0.10') + moneyToCents('0.20');
    expect(total, 30);
    expect(centsToMoney(total), '0.30');
  });

  test('"você economiza" usa só mercados completos', () {
    Market market(int id) => Market(
          id: id,
          name: 'M$id',
          tradeName: 'M$id',
          type: MarketType.market,
          address: const Address(),
          location: const LatLng(0, 0),
        );
    final comparison = Comparison(
      itemsCount: 3,
      totals: [
        MarketTotal(market: market(1), total: '10.00', availableItems: 3),
        MarketTotal(market: market(2), total: '12.50', availableItems: 3),
        MarketTotal(
          market: market(3),
          total: '5.00',
          availableItems: 2,
          missingItems: const [MissingItem(id: 9, name: 'Azeite')],
        ),
      ],
      cheapestMarketId: 1,
    );
    expect(comparison.savingsCents, 250);
  });

  test('chave canónica da comparação é estável e reversível', () {
    const items = [
      CompareItem(productId: 15, quantity: 1),
      CompareItem(productId: 12, quantity: 2),
    ];
    expect(CompareItem.keyOf(items), '12:2,15:1');
    final back = CompareItem.fromKey('12:2,15:1');
    expect(back.map((i) => (i.productId, i.quantity)), [(12, 2), (15, 1)]);
  });

  test('formatCents separa os milhares com ponto', () {
    expect(formatCents(489), 'R\$ 4,89');
    expect(formatCents(99999), 'R\$ 999,99');
    expect(formatCents(100000), 'R\$ 1.000,00');
    expect(formatCents(123456), 'R\$ 1.234,56');
    expect(formatCents(123456789), 'R\$ 1.234.567,89');
    expect(formatCents(-123456), '-R\$ 1.234,56');
    expect(formatCents(0), 'R\$ 0,00');
  });

  group('comparação: melhor, pior e diferença só entre cabazes completos', () {
    Market market(int id) => Market(
          id: id,
          name: 'M$id',
          tradeName: 'M$id',
          type: MarketType.market,
          address: const Address(),
          location: const LatLng(0, 0),
        );
    MarketTotal total(int id, String value, {bool missing = false}) =>
        MarketTotal(
          market: market(id),
          total: value,
          availableItems: missing ? 2 : 3,
          missingItems: missing
              ? const [MissingItem(id: 9, name: 'Arroz')]
              : const [],
        );

    test('diferença para o mais barato, pelo valor e não pela ordem', () {
      final c = Comparison(itemsCount: 3, totals: [
        total(1, '12.50'),
        total(2, '10.00'),
        total(3, '11.20'),
      ]);
      expect(c.bestTotalCents, 1000);
      expect(c.ranks, [PriceRank.neutral, PriceRank.best, PriceRank.neutral]);
      expect(c.deltaCents(c.totals[0]), 250);
      expect(c.deltaCents(c.totals[1]), isNull, reason: 'é o mais barato');
      expect(c.deltaCents(c.totals[2]), 120);
      expect(c.savingsCents, 250);
    });

    test('cabaz com itens em falta nunca é o mais barato nem tem diferença',
        () {
      final c = Comparison(
        itemsCount: 3,
        // O servidor aponta o mais "barato" — que é um cabaz incompleto.
        cheapestMarketId: 1,
        totals: [
          total(1, '6.00', missing: true),
          total(2, '10.00'),
          total(3, '12.00'),
        ],
      );
      expect(c.bestTotalCents, 1000);
      expect(c.ranks, [PriceRank.neutral, PriceRank.best, PriceRank.neutral]);
      expect(c.deltaCents(c.totals[0]), isNull);
      expect(c.deltaCents(c.totals[2]), 200);
    });

    test('empate no mais barato: os dois a verde e sem diferença', () {
      final c = Comparison(itemsCount: 3, totals: [
        total(1, '10.00'),
        total(2, '10.00'),
        total(3, '11.00'),
      ]);
      expect(c.ranks, [PriceRank.best, PriceRank.best, PriceRank.neutral]);
      expect(c.deltaCents(c.totals[1]), isNull);
    });

    test('sem cheapest_market_id o resultado é o mesmo', () {
      final c = Comparison(
          itemsCount: 3, totals: [total(1, '10.00'), total(2, '12.00')]);
      expect(c.cheapestMarketId, isNull);
      expect(c.ranks, [PriceRank.best, PriceRank.neutral]);
      expect(c.deltaCents(c.totals[1]), 200);
    });

    test('bestTotal é o do valor mais baixo entre os completos, não o '
        'primeiro da lista', () {
      final c = Comparison(itemsCount: 3, totals: [
        total(1, '6.00', missing: true), // primeiro, mas incompleto
        total(2, '12.00'),
        total(3, '10.00'),
      ]);
      expect(c.bestTotal!.market.id, 3);
      expect(
        Comparison(itemsCount: 3, totals: [total(1, '6.00', missing: true)])
            .bestTotal,
        isNull,
        reason: 'sem cabaz completo não há "melhor" para o histórico',
      );
    });

    test('nenhum cabaz completo: nada é o melhor', () {
      final c = Comparison(itemsCount: 3, totals: [
        total(1, '6.00', missing: true),
        total(2, '7.00', missing: true),
      ]);
      expect(c.bestTotalCents, isNull);
      expect(c.ranks, everyElement(PriceRank.neutral));
      expect(c.deltaCents(c.totals[1]), isNull);
      expect(c.savingsCents, 0);
    });
  });
}
