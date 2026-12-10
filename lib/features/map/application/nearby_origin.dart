import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import 'location_controller.dart';

/// Origem "grossa" para pedidos à API (`/markets/nearby`, `/fuels`…):
/// segue o [mapLocationProvider] mas só muda quando o utilizador se
/// afasta mais de [thresholdKm] — em modo GPS não refazemos pedidos a
/// cada 10 m; a distância exacta é recalculada localmente nos ecrãs.
class NearbyOrigin extends Notifier<LatLng?> {
  static const thresholdKm = 2.0;

  @override
  LatLng? build() {
    ref.listen(mapLocationProvider, (_, next) {
      final point = next.value?.point;
      if (point == null) {
        if (state != null) state = null;
        return;
      }
      final current = state;
      if (current == null ||
          const Distance().as(LengthUnit.Kilometer, current, point) >
              thresholdKm) {
        state = point;
      }
    });
    return ref.read(mapLocationProvider).value?.point;
  }
}

final nearbyOriginProvider =
    NotifierProvider<NearbyOrigin, LatLng?>(NearbyOrigin.new);

/// Origem exacta (GPS em movimento ou morada) para distâncias locais.
final exactOriginProvider = Provider<LatLng?>(
    (ref) => ref.watch(mapLocationProvider).value?.point);
