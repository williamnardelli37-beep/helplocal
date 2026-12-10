import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/paged.dart';
import '../../markets/domain/market.dart';
import '../domain/product.dart';

export '../domain/product.dart';

/// Catálogo: categorias, pesquisa de produtos e comparação por produto.
abstract class CatalogRepository {
  Future<List<Category>> categories();
  Future<Paged<Product>> searchProducts({
    String? q,
    int? categoryId,
    String? ean,
    String? cursor,
  });
  Future<Product> product(int id);
  Future<ProductCompare> compareProduct(int id, {LatLng? origin});
}

class ApiCatalogRepository implements CatalogRepository {
  ApiCatalogRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Category>> categories() async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/catalog/categories');
      return parseList(r.data!, Category.fromJson);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<Paged<Product>> searchProducts({
    String? q,
    int? categoryId,
    String? ean,
    String? cursor,
  }) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>(
        '/products',
        queryParameters: {
          if (q != null && q.isNotEmpty) 'q': q,
          'category_id': ?categoryId,
          if (ean != null && ean.isNotEmpty) 'ean': ean,
          'cursor': ?cursor,
        },
      );
      return parsePage(r.data!, Product.fromJson);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<Product> product(int id) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/products/$id');
      return Product.fromJson(r.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<ProductCompare> compareProduct(int id, {LatLng? origin}) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>(
        '/products/$id/compare',
        queryParameters: originQuery(origin),
      );
      return ProductCompare.fromJson(r.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}

/// `lat`/`lng` opcionais de query.
Map<String, dynamic> originQuery(LatLng? origin) => origin == null
    ? const {}
    : {'lat': origin.latitude, 'lng': origin.longitude};

final catalogRepositoryProvider = Provider<CatalogRepository>(
    (ref) => ApiCatalogRepository(ref.watch(dioProvider)));
