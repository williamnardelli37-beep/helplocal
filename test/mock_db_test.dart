import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/mock/mock_db.dart';
import 'package:latlong2/latlong.dart';

void main() {
  late MockDb db;

  setUpAll(() {
    db = MockDb.parse(File('test/fixtures/db.json').readAsStringSync());
  });

  test('base mock carrega com os volumes esperados', () {
    expect(db.users, hasLength(2));
    expect(db.markets, hasLength(7));
    expect(db.fuelStations, hasLength(7));
    expect(db.products, hasLength(30));
    expect(db.fuelTypes, hasLength(5));
    expect(db.banners, isNotEmpty);
    expect(db.notifications, isNotEmpty);
  });

  test('todos os mercados têm preço para todos os produtos', () {
    for (final market in db.markets) {
      expect(market.productPrices, hasLength(db.products.length),
          reason: '${market.tradeName} está sem preços completos');
      for (final price in market.productPrices.values) {
        expect(price, greaterThan(0));
      }
    }
  });

  test('todos os postos têm preço para todos os combustíveis', () {
    for (final station in db.fuelStations) {
      expect(station.fuelPrices.keys.toSet(),
          db.fuelTypes.map((f) => f.id).toSet());
    }
  });

  test('procura de utilizador aceita CPF com ou sem máscara', () {
    expect(db.userByCpf('035.169.470-63')?.name, 'Alisson Agostinetto');
    expect(db.userByCpf('03516947063')?.name, 'Alisson Agostinetto');
    expect(db.userByCpf('111.111.111-11'), isNull);
  });

  test('total do carrinho soma quantidades × preços do mercado', () {
    final market = db.markets.first;
    final p1 = db.products[0].id;
    final p2 = db.products[1].id;
    final expected =
        market.productPrices[p1]! * 2 + market.productPrices[p2]! * 3;
    expect(market.cartTotal({p1: 2, p2: 3}), closeTo(expected, 0.001));
  });

  test('comparação encontra um vencedor único para um carrinho', () {
    final cart = {for (final p in db.products.take(5)) p.id: 1};
    final totals = [for (final m in db.markets) m.cartTotal(cart)];
    final best = totals.reduce((a, b) => a < b ? a : b);
    expect(totals.where((t) => t == best), hasLength(1));
  });

  test('geolocalizações estão na região de Caxias do Sul', () {
    final centro = LatLng(-29.168, -51.179);
    for (final m in [...db.markets, ...db.fuelStations]) {
      expect(m.distanceKmFrom(centro), lessThan(30),
          reason: '${m.tradeName} está fora da região');
    }
  });
}
