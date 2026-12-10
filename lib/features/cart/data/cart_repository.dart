import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../catalog/data/catalog_repository.dart' show originQuery;
import '../../compare/domain/comparison.dart';
import '../domain/cart.dart';

export '../domain/cart.dart';

/// Carrinho no servidor (E2). Escritas requerem email verificado.
abstract class CartRepository {
  Future<Cart> get();

  /// Substitui tudo — migração do carrinho local e reconciliação.
  Future<Cart> replace(List<CompareItem> items);
  Future<Cart> putItem(int productId, int quantity);
  Future<void> removeItem(int productId);
  Future<void> clear();
  Future<Comparison> totals({LatLng? origin});
}

class ApiCartRepository implements CartRepository {
  ApiCartRepository(this._dio);

  final Dio _dio;

  Cart _cart(Response<Map<String, dynamic>> r) =>
      Cart.fromJson(r.data!['data'] as Map<String, dynamic>);

  @override
  Future<Cart> get() async {
    try {
      return _cart(await _dio.get<Map<String, dynamic>>('/cart'));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<Cart> replace(List<CompareItem> items) async {
    try {
      return _cart(await _dio.put<Map<String, dynamic>>('/cart', data: {
        'items': [for (final i in items) i.toJson()],
      }));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<Cart> putItem(int productId, int quantity) async {
    try {
      return _cart(await _dio.put<Map<String, dynamic>>(
          '/cart/items/$productId',
          data: {'quantity': quantity}));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> removeItem(int productId) async {
    try {
      await _dio.delete<void>('/cart/items/$productId');
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _dio.delete<void>('/cart');
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<Comparison> totals({LatLng? origin}) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/cart/totals',
          queryParameters: originQuery(origin));
      return Comparison.fromJson(r.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}

final cartRepositoryProvider = Provider<CartRepository>(
    (ref) => ApiCartRepository(ref.watch(dioProvider)));
