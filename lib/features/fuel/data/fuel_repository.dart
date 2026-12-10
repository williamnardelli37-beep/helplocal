import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/paged.dart';
import '../../catalog/data/catalog_repository.dart' show originQuery;
import '../domain/fuel.dart';

export '../domain/fuel.dart';

abstract class FuelRepository {
  Future<List<FuelType>> types();

  /// Postos ordenados por preço/L asc.
  Future<List<FuelOffer>> offers(String typeSlug, {LatLng? origin});
}

class ApiFuelRepository implements FuelRepository {
  ApiFuelRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<FuelType>> types() async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/fuels/types');
      return parseList(r.data!, FuelType.fromJson);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<List<FuelOffer>> offers(String typeSlug, {LatLng? origin}) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/fuels',
          queryParameters: {'type': typeSlug, ...originQuery(origin)});
      return parseList(r.data!, FuelOffer.fromJson);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}

final fuelRepositoryProvider = Provider<FuelRepository>(
    (ref) => ApiFuelRepository(ref.watch(dioProvider)));
