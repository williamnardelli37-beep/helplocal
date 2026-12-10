import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../auth/application/auth_controller.dart';
import 'gps_service.dart';

/// Origem do utilizador no mapa.
class MapOrigin {
  const MapOrigin(this.point, {this.live = false});

  final LatLng point;

  /// `true` quando [point] vem do GPS em tempo real; `false` quando é o
  /// endereço registado.
  final bool live;
}

/// Origem do utilizador no mapa.
///
/// Por omissão usa o endereço registado (como a v1 com o toggle OFF);
/// [startTracking] passa a seguir o GPS em contínuo até [stopTracking]
/// ou até o provider ser destruído (logout, saída do ecrã).
class MapLocationController extends AsyncNotifier<MapOrigin?> {
  StreamSubscription<LatLng>? _sub;

  @override
  Future<MapOrigin?> build() async {
    ref.onDispose(_cancelStream);
    // `watch` aqui: logout recomeça do endereço registado (e cancela o
    // stream via onDispose).
    // Só a morada interessa: outras alterações à sessão (revalidação do
    // `/me`) não devem reiniciar o stream GPS.
    final location = ref.watch(
        authControllerProvider.select((a) => a.value?.user.address.latLng));
    return _registeredOrigin(location);
  }

  /// Endereço registado; `null` sem sessão ou sem lat/lng no perfil
  /// (a API só os preenche depois do `PATCH /auth/me`).
  MapOrigin? _registeredOrigin(LatLng? location) =>
      location == null ? null : MapOrigin(location);

  /// Pede permissão, obtém uma primeira leitura e fica a seguir o GPS.
  /// Devolve `false` se não for possível (mantém o endereço registado).
  Future<bool> startTracking() async {
    final gps = ref.read(gpsServiceProvider);
    if (!await gps.requestAccess()) return false;
    _cancelStream();
    try {
      state = AsyncData(MapOrigin(await gps.current(), live: true));
    } catch (_) {
      return false;
    }
    _sub = gps.watch().listen(
          (p) => state = AsyncData(MapOrigin(p, live: true)),
          // GPS desligado a meio, etc. — volta ao endereço registado.
          onError: (Object _) => stopTracking(),
        );
    return true;
  }

  /// Pára o GPS e volta ao endereço registado.
  Future<void> stopTracking() async {
    _cancelStream();
    state = AsyncData(_registeredOrigin(
        ref.read(authControllerProvider).value?.user.address.latLng));
  }

  /// Síncrono de propósito: o future de `cancel()` nasce na zona raiz e
  /// nunca completa sob o relógio falso dos widget tests.
  void _cancelStream() {
    unawaited(_sub?.cancel());
    _sub = null;
  }
}

final mapLocationProvider =
    AsyncNotifierProvider<MapLocationController, MapOrigin?>(
        MapLocationController.new);
