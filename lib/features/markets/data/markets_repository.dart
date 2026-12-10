import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/paged.dart';
import '../../catalog/data/catalog_repository.dart' show originQuery;
import '../domain/market.dart';

export '../domain/market.dart';

/// Mercados e postos: listagem, proximidade, perfil, preços e avaliação.
abstract class MarketsRepository {
  Future<Paged<Market>> markets({
    LatLng? origin,
    MarketType? type,
    String? q,
    String? cursor,
  });

  /// Pins do mapa e "mercados próximos": não paginado, sem `hours`.
  Future<List<Market>> nearby(LatLng origin,
      {double radiusKm = 15, MarketType? type});
  Future<Market> market(int id, {LatLng? origin});
  Future<Paged<MarketPrice>> prices(
    int id, {
    String? q,
    String sort = 'name',
    bool onlyCheapest = false,
    String? cursor,
  });
  Future<List<MarketFuelPrice>> fuelPrices(int id);

  /// Requer email verificado (`403 email_unverified`).
  Future<EvaluationResult> evaluate(int id, int rating);
}

class ApiMarketsRepository implements MarketsRepository {
  ApiMarketsRepository(this._dio);

  final Dio _dio;

  @override
  Future<Paged<Market>> markets({
    LatLng? origin,
    MarketType? type,
    String? q,
    String? cursor,
  }) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/markets',
          queryParameters: {
            ...originQuery(origin),
            if (type != null) 'type': type.apiValue,
            if (q != null && q.isNotEmpty) 'q': q,
            'cursor': ?cursor,
          });
      return parsePage(r.data!, Market.fromJson);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<List<Market>> nearby(LatLng origin,
      {double radiusKm = 15, MarketType? type}) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/markets/nearby',
          queryParameters: {
            ...originQuery(origin),
            'radius_km': radiusKm,
            if (type != null) 'type': type.apiValue,
          });
      return parseList(r.data!, Market.fromJson);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<Market> market(int id, {LatLng? origin}) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/markets/$id',
          queryParameters: originQuery(origin));
      return Market.fromJson(r.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<Paged<MarketPrice>> prices(
    int id, {
    String? q,
    String sort = 'name',
    bool onlyCheapest = false,
    String? cursor,
  }) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/markets/$id/prices',
          queryParameters: {
            if (q != null && q.isNotEmpty) 'q': q,
            'sort': sort,
            // Booleanos em query são 1/0 (contrato v1.1).
            if (onlyCheapest) 'only_cheapest': 1,
            'cursor': ?cursor,
          });
      return parsePage(r.data!, MarketPrice.fromJson);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<List<MarketFuelPrice>> fuelPrices(int id) async {
    try {
      final r =
          await _dio.get<Map<String, dynamic>>('/markets/$id/fuel-prices');
      return parseList(r.data!, MarketFuelPrice.fromJson);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<EvaluationResult> evaluate(int id, int rating) async {
    try {
      final r = await _dio.put<Map<String, dynamic>>(
          '/markets/$id/evaluation',
          data: {'rating': rating});
      return EvaluationResult.fromJson(r.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}

final marketsRepositoryProvider = Provider<MarketsRepository>(
    (ref) => ApiMarketsRepository(ref.watch(dioProvider)));
