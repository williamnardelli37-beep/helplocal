import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Limites comuns a todos os mapas da app. Sem eles o pinch levava o zoom
/// a 90+ (os tiles OSM e Esri só existem até 19 e os pedidos davam erro)
/// ou a 0 (o mundo inteiro num selo), e o arrasto passava dos polos.
abstract final class MapLimits {
  /// Continente inteiro; abaixo disto não há nada útil para mostrar.
  static const minZoom = 3.0;

  /// Zoom máximo com tiles reais (OSM e Esri World Imagery).
  static const maxZoom = 19.0;

  /// A câmara não sai do mapa por cima nem por baixo.
  static const cameraConstraint = CameraConstraint.containLatitude();

  /// Centro de Caxias do Sul (a cidade da base inicial): onde os mapas
  /// abrem quando não há localização nenhuma.
  static const fallbackCenter = LatLng(-29.168, -51.179);

  static double clampZoom(double zoom) =>
      zoom.clamp(minZoom, maxZoom).toDouble();
}
