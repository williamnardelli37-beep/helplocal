import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Porque é que o GPS pode (ou não) ser usado.
enum GpsAccess {
  granted,

  /// Recusada desta vez: pode voltar a pedir-se.
  denied,

  /// Recusada para sempre: só nas definições da app.
  deniedForever,

  /// Localização do aparelho desligada.
  serviceOff;

  bool get isGranted => this == granted;
}

/// Acesso ao GPS do dispositivo, isolado atrás de um contrato para que os
/// testes injectem posições sem tocar no `geolocator`.
abstract class GpsService {
  /// Garante permissão e serviço ligado; `false` se não for possível usar
  /// o GPS (permissão negada ou localização desligada).
  Future<bool> requestAccess();

  /// Como [requestAccess], mas diz porquê — para a UI propor o passo certo.
  Future<GpsAccess> access();

  /// Abre as definições onde se resolve [reason] (da app ou do aparelho).
  Future<void> openSettings(GpsAccess reason);

  /// Uma leitura imediata, para centrar o mapa sem esperar pelo stream.
  Future<LatLng> current();

  /// Posições contínuas enquanto o utilizador se move.
  Stream<LatLng> watch();
}

class GeolocatorGpsService implements GpsService {
  const GeolocatorGpsService();

  /// Só emite depois de o utilizador andar pelo menos isto — poupa bateria
  /// e evita rebuilds do mapa por micro-oscilações do GPS.
  static const distanceFilterMeters = 10;

  static const _settings = LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: distanceFilterMeters,
  );

  @override
  Future<bool> requestAccess() async => (await access()).isGranted;

  @override
  Future<GpsAccess> access() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return GpsAccess.serviceOff;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.denied => GpsAccess.denied,
      LocationPermission.deniedForever => GpsAccess.deniedForever,
      LocationPermission.whileInUse || LocationPermission.always => GpsAccess.granted,
      LocationPermission.unableToDetermine => GpsAccess.denied,
    };
  }

  @override
  Future<void> openSettings(GpsAccess reason) async {
    if (reason == GpsAccess.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  @override
  Future<LatLng> current() async {
    final p = await Geolocator.getCurrentPosition(locationSettings: _settings);
    return LatLng(p.latitude, p.longitude);
  }

  @override
  Stream<LatLng> watch() => Geolocator.getPositionStream(
        locationSettings: _settings,
      ).map((p) => LatLng(p.latitude, p.longitude));
}

final gpsServiceProvider =
    Provider<GpsService>((ref) => const GeolocatorGpsService());
