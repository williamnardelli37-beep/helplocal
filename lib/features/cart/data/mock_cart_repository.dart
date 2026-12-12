import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/mock/mock_db.dart';
import '../../../core/mock/mock_mappers.dart';
import '../../compare/data/mock_compare_repository.dart';
import '../../compare/domain/comparison.dart';
import 'cart_repository.dart';

/// Carrinho "no servidor" simulado em `shared_preferences` — só em
/// `flutter test`.
class MockCartRepository implements CartRepository {
  MockCartRepository(Ref ref)
      : _map = MockMappers(ref.read(mockDbProvider)),
        _compare = MockCompareRepository(ref);

  final MockMappers _map;
  final MockCompareRepository _compare;

  static const key = 'mock.cart';

  Future<Map<int, int>> _read() async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <int, int>{};
      for (final entry in decoded.entries) {
        final id = int.tryParse(entry.key.toString());
        final quantity = entry.value is num
            ? (entry.value as num).toInt()
            : int.tryParse('${entry.value}');
        if (id != null && id > 0 && quantity != null && quantity > 0) {
          result[id] = quantity;
        }
      }
      return result;
    } catch (_) {
      // Cache inválida não pode bloquear o carrinho; começa vazio.
      return {};
    }
  }

  Future<Cart> _write(Map<int, int> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        key, jsonEncode(items.map((k, v) => MapEntry('$k', v))));
    return _toCart(items);
  }

  Cart _toCart(Map<int, int> items) => Cart(items: [
        for (final e in items.entries)
          if (_map.mockProduct(e.key) case final p?)
            CartItem(product: _map.product(p), quantity: e.value),
      ]);

  @override
  Future<Cart> get() async => _toCart(await _read());

  @override
  Future<Cart> replace(List<CompareItem> items) =>
      _write({for (final i in items) i.productId: i.quantity});

  @override
  Future<Cart> putItem(int productId, int quantity) async =>
      _write({...await _read(), productId: quantity});

  @override
  Future<void> removeItem(int productId) async =>
      _write({...await _read()}..remove(productId));

  @override
  Future<void> clear() async => _write({});

  @override
  Future<Comparison> totals({LatLng? origin}) async => _compare.compareSync(
        [
          for (final e in (await _read()).entries)
            CompareItem(productId: e.key, quantity: e.value),
        ],
        origin: origin,
      );
}
