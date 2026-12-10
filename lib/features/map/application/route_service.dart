import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

/// Resultado de uma rota por estrada.
class RouteResult {
  const RouteResult({
    required this.distanceKm,
    required this.durationMin,
    required this.points,
  });

  final double distanceKm;
  final int durationMin;

  /// Geometria da rota para desenhar no mapa.
  final List<LatLng> points;
}

/// Distância e duração por estrada via OSRM (servidor público de
/// demonstração — grátis, sem chave, sem trânsito em tempo real).
///
/// Trânsito/congestionamento exige TomTom ou HERE (tiers grátis com
/// chave) — decisão registada no roadmap. Para navegação com trânsito,
/// o "Como chegar" abre o Google Maps.
class RouteService {
  RouteService(this._dio);

  final Dio _dio;

  static const _base = 'https://router.project-osrm.org/route/v1/driving';

  Future<RouteResult> route(LatLng from, LatLng to) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/${from.longitude},${from.latitude};'
      '${to.longitude},${to.latitude}',
      queryParameters: {'overview': 'full', 'geometries': 'geojson'},
    );
    final route =
        (response.data!['routes'] as List).first as Map<String, dynamic>;
    final coords =
        (route['geometry'] as Map<String, dynamic>)['coordinates'] as List;
    return RouteResult(
      distanceKm: (route['distance'] as num) / 1000,
      durationMin: ((route['duration'] as num) / 60).ceil(),
      points: [
        for (final c in coords)
          LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
      ],
    );
  }
}

final routeServiceProvider = Provider<RouteService>(
  (ref) => RouteService(Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 8),
  ))),
);

/// Permite aos testes desligar os tiles de rede do mapa.
final mapTilesEnabledProvider = Provider<bool>((ref) => true);
