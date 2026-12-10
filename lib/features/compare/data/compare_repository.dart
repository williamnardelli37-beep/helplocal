import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../catalog/data/catalog_repository.dart' show originQuery;
import '../domain/comparison.dart';

export '../domain/comparison.dart';

/// `POST /compare` — stateless, máx. 100 itens.
abstract class CompareRepository {
  Future<Comparison> compare(List<CompareItem> items, {LatLng? origin});
}

class ApiCompareRepository implements CompareRepository {
  ApiCompareRepository(this._dio);

  final Dio _dio;

  @override
  Future<Comparison> compare(List<CompareItem> items,
      {LatLng? origin}) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>('/compare', data: {
        'items': [for (final i in items) i.toJson()],
        ...originQuery(origin),
      });
      return Comparison.fromJson(r.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}

final compareRepositoryProvider = Provider<CompareRepository>(
    (ref) => ApiCompareRepository(ref.watch(dioProvider)));
