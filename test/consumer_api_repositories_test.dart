import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/network/api_exception.dart';
import 'package:helplocal_app/features/cart/data/cart_repository.dart';
import 'package:helplocal_app/features/catalog/data/catalog_repository.dart';
import 'package:helplocal_app/features/compare/data/compare_repository.dart';
import 'package:helplocal_app/features/content/data/content_repository.dart';
import 'package:helplocal_app/features/markets/data/markets_repository.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:latlong2/latlong.dart';

const _base = 'http://api.test/api/v2';

Map<String, dynamic> _product(int id, {String? minPrice = '24.74'}) => {
      'id': id,
      'name': 'Arroz parboilizado Tio João 5kg',
      'ean': '7893500020158',
      'unit': '5kg',
      'image_url': null,
      'brand': {'id': 3, 'name': 'Tio João'},
      'category': {'id': 1, 'name': 'Mercearia'},
      'min_price': minPrice,
      'offers_count': 6,
    };

Map<String, dynamic> _market(int id, {double? distance = 1.2}) => {
      'id': id,
      'name': 'Companhia Zaffari & Bourbon',
      'trade_name': 'Zaffari',
      'logo_url': 'http://localhost/storage/seed/markets/zaffari.png',
      'type': 'market',
      'phone': '5554322090000',
      'address': {
        'street': 'Rua Os Dezoito do Forte',
        'number': '2440',
        'district': 'São Pelegrino',
        'city': 'Caxias do Sul',
        'state': 'RS',
        'cep': null,
        'formatted':
            'Rua Os Dezoito do Forte, 2440 - São Pelegrino, Caxias do Sul - RS',
      },
      'location': {'lat': -29.1601, 'lng': -51.1685},
      'distance_km': distance,
      'rating': 4.7,
      'rating_count': 322,
      'prices_updated_at': '2026-09-16T08:00:00-03:00',
      'is_open': true,
      'hours': [
        {'day': 1, 'opens_at': '08:00', 'closes_at': '22:00'},
        {'day': 0, 'opens_at': '08:30', 'closes_at': '20:00'},
      ],
    };

void main() {
  late Dio dio;
  late DioAdapter adapter;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: _base));
    adapter = DioAdapter(dio: dio);
  });

  group('CatalogRepository', () {
    test('searchProducts envia a query e lê a página com cursor', () async {
      adapter.onGet(
        '/products',
        (server) => server.reply(200, {
          'data': [_product(12)],
          'links': {'next': '$_base/products?cursor=abc&per_page=20', 'prev': null},
          'meta': {'per_page': 20},
        }),
        queryParameters: {'q': 'arroz', 'category_id': 1},
      );

      final page = await ApiCatalogRepository(dio)
          .searchProducts(q: 'arroz', categoryId: 1);

      expect(page.items.single.id, 12);
      expect(page.items.single.minPrice, '24.74');
      expect(page.items.single.minPriceCents, 2474);
      expect(page.items.single.brand?.name, 'Tio João');
      expect(page.nextCursor, 'abc');
      expect(page.hasMore, isTrue);
    });

    test('ean é filtro exacto e min_price nulo fica nulo', () async {
      adapter.onGet(
        '/products',
        (server) => server.reply(200, {
          'data': [_product(12, minPrice: null)],
          'links': {'next': null},
          'meta': {'per_page': 20},
        }),
        queryParameters: {'ean': '7893500020158'},
      );
      final page =
          await ApiCatalogRepository(dio).searchProducts(ean: '7893500020158');
      expect(page.items.single.minPrice, isNull);
      expect(page.hasMore, isFalse);
    });
  });

  group('MarketsRepository', () {
    test('nearby envia lat/lng/raio e lê distance_km como float', () async {
      adapter.onGet(
        '/markets/nearby',
        (server) => server.reply(200, {'data': [_market(1)]}),
        queryParameters: {'lat': -29.1634, 'lng': -51.1797, 'radius_km': 15.0},
      );
      final markets = await ApiMarketsRepository(dio)
          .nearby(const LatLng(-29.1634, -51.1797));
      final m = markets.single;
      expect(m.id, 1);
      expect(m.type, MarketType.market);
      expect(m.distanceKm, 1.2);
      expect(m.address.display,
          'Rua Os Dezoito do Forte, 2440 - São Pelegrino, Caxias do Sul - RS');
      expect(m.isOpen, isTrue);
      expect(m.hours.length, 2);
      expect(m.phone, '5554322090000');
      expect(m.logoUrl, 'http://localhost/storage/seed/markets/zaffari.png');
    });

    test('market lê my_evaluation e sem lat/lng distance_km vem nulo',
        () async {
      adapter.onGet(
        '/markets/1',
        (server) => server.reply(200, {
          'data': {..._market(1, distance: null), 'my_evaluation': {'rating': 4}},
        }),
      );
      final m = await ApiMarketsRepository(dio).market(1);
      expect(m.myEvaluation, 4);
      expect(m.distanceKm, isNull);
    });

    test('prices lê is_cheapest e o preço como string', () async {
      adapter.onGet(
        '/markets/1/prices',
        (server) => server.reply(200, {
          'data': [
            {
              'product': _product(12),
              'price': '24.74',
              'is_cheapest': true,
              'updated_at': '2026-09-16T08:00:00-03:00',
            },
          ],
          'links': {'next': null},
          'meta': {'per_page': 50},
        }),
        queryParameters: {'q': 'arroz', 'sort': 'price', 'only_cheapest': 1},
      );
      final page = await ApiMarketsRepository(dio)
          .prices(1, q: 'arroz', sort: 'price', onlyCheapest: true);
      expect(page.items.single.price, '24.74');
      expect(page.items.single.priceCents, 2474);
      expect(page.items.single.isCheapest, isTrue);
    });

    test('evaluate envia o rating e 403 email_unverified preserva o code',
        () async {
      adapter
        ..onPut(
          '/markets/1/evaluation',
          (server) => server.reply(200, {
            'data': {'rating': 4, 'market': {'rating': 4.6, 'rating_count': 323}},
          }),
          data: {'rating': 4},
        )
        ..onPut(
          '/markets/2/evaluation',
          (server) => server.reply(403, {
            'message': 'Confirme seu email.',
            'code': 'email_unverified',
          }),
          data: {'rating': 5},
        );
      final repo = ApiMarketsRepository(dio);
      final result = await repo.evaluate(1, 4);
      expect(result.marketRating, 4.6);
      expect(result.marketRatingCount, 323);
      await expectLater(
        repo.evaluate(2, 5),
        throwsA(isA<ApiException>()
            .having((e) => e.code, 'code', 'email_unverified')),
      );
    });
  });

  group('CompareRepository', () {
    test('compare envia items + origem e lê totals ordenados', () async {
      adapter.onPost(
        '/compare',
        (server) => server.reply(200, {
          'data': {
            'items_count': 3,
            'totals': [
              {
                'market': _market(1),
                'total': '82.15',
                'available_items': 3,
                'missing_items': [],
              },
              {
                'market': _market(2),
                'total': '60.00',
                'available_items': 2,
                'missing_items': [{'id': 61, 'name': 'Azeite 500ml'}],
              },
            ],
            'cheapest_market_id': 1,
          },
        }),
        data: {
          'items': [
            {'product_id': 12, 'quantity': 2},
            {'product_id': 15, 'quantity': 1},
          ],
          'lat': -29.1634,
          'lng': -51.1797,
        },
      );
      final c = await ApiCompareRepository(dio).compare(
        const [
          CompareItem(productId: 12, quantity: 2),
          CompareItem(productId: 15, quantity: 1),
        ],
        origin: const LatLng(-29.1634, -51.1797),
      );
      expect(c.cheapestMarketId, 1);
      expect(c.totals.first.totalCents, 8215);
      expect(c.totals.last.missingItems.single.name, 'Azeite 500ml');
      expect(c.savingsCents, 0); // só um mercado completo
    });
  });

  group('CartRepository', () {
    test('putItem envia a quantidade e lê o carrinho', () async {
      adapter.onPut(
        '/cart/items/12',
        (server) => server.reply(200, {
          'data': {
            'items': [
              {'product': _product(12), 'quantity': 2, 'updated_at': '2026-09-16T08:00:00-03:00'},
            ],
            'items_count': 2,
            'updated_at': '2026-09-16T08:00:00-03:00',
          },
        }),
        data: {'quantity': 2},
      );
      final cart = await ApiCartRepository(dio).putItem(12, 2);
      expect(cart.items.single.productId, 12);
      expect(cart.itemsCount, 2);
    });

    test('replace envia todos os itens (migração)', () async {
      adapter.onPut(
        '/cart',
        (server) => server.reply(200, {
          'data': {'items': [], 'items_count': 0, 'updated_at': null},
        }),
        data: {
          'items': [
            {'product_id': 12, 'quantity': 2},
          ],
        },
      );
      final cart = await ApiCartRepository(dio)
          .replace(const [CompareItem(productId: 12, quantity: 2)]);
      expect(cart.isEmpty, isTrue);
    });
  });

  group('ContentRepository', () {
    test('preferências mapeiam snake_case ↔ camelCase', () async {
      adapter.onPut(
        '/me/notification-preferences',
        (server) => server.reply(200, {
          'data': {
            'new_features': true,
            'newsletter': false,
            'offers': true,
            'rewards': true,
            'sounds': false,
          },
        }),
        data: {
          'new_features': true,
          'newsletter': false,
          'offers': true,
          'rewards': true,
          'sounds': false,
        },
      );
      final prefs = await ApiContentRepository(dio).savePrefs(
          const NotificationPrefs().withKey('newsletter', false).withKey('sounds', false));
      expect(prefs['newsletter'], isFalse);
      expect(prefs['newFeatures'], isTrue);
    });

    test('notifications lê a página e o tipo', () async {
      adapter.onGet(
        '/notifications',
        (server) => server.reply(200, {
          'data': [
            {
              'id': 1,
              'type': 'reward',
              'title': 'Você ganhou',
              'body': null,
              'created_at': '2026-09-16T08:00:00-03:00',
            },
          ],
          'links': {'next': null},
          'meta': {'per_page': 20},
        }),
      );
      final page = await ApiContentRepository(dio).notifications();
      // Servidor v1.5 (sem `type_info`): cai no tipo de sempre.
      expect(page.items.single.type.key, 'reward');
      expect(page.items.single.type.icon, 'gift');
      expect(page.items.single.type.category, 'rewards');
      expect(page.items.single.imageUrl, isNull);
      expect(page.items.single.market, isNull);
    });
  });
}
