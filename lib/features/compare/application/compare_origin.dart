import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../auth/application/auth_controller.dart';
import '../../map/application/nearby_origin.dart';

/// De onde se compara: a origem normal da app (GPS em tempo real ou a
/// morada), a morada guardada, ou um ponto escolhido no mapa — para
/// comparar longe de onde se está (trabalho, outra cidade) sem mexer no
/// perfil nem no GPS.
enum CompareOriginMode { current, address, picked }

class CompareOrigin {
  const CompareOrigin(this.mode, [this.picked]);

  final CompareOriginMode mode;

  /// Só em [CompareOriginMode.picked].
  final LatLng? picked;
}

/// Escolha da sessão: dura enquanto a app estiver aberta **e o utilizador
/// for o mesmo** — o ponto escolhido por uma conta não passa para a
/// seguinte depois do logout.
class CompareOriginController extends Notifier<CompareOrigin> {
  @override
  CompareOrigin build() {
    // Mudar de utilizador (logout, outra conta) repõe a origem normal.
    ref.watch(authControllerProvider.select((a) => a.value?.user.id));
    return const CompareOrigin(CompareOriginMode.current);
  }

  void useCurrent() => state = const CompareOrigin(CompareOriginMode.current);
  void useAddress() => state = const CompareOrigin(CompareOriginMode.address);
  void usePicked(LatLng point) =>
      state = CompareOrigin(CompareOriginMode.picked, point);
}

final compareOriginProvider =
    NotifierProvider<CompareOriginController, CompareOrigin>(
      CompareOriginController.new,
    );

final _addressPointProvider = Provider<LatLng?>(
  (ref) => ref.watch(
    authControllerProvider.select((a) => a.value?.user.address.latLng),
  ),
);

/// Ponto exacto para as distâncias mostradas.
final compareDistanceOriginProvider = Provider<LatLng?>((ref) {
  final choice = ref.watch(compareOriginProvider);
  return switch (choice.mode) {
    CompareOriginMode.current => ref.watch(exactOriginProvider),
    CompareOriginMode.address => ref.watch(_addressPointProvider),
    CompareOriginMode.picked => choice.picked,
  };
});

/// Ponto enviado ao `POST /compare`. Na origem normal usa a "grossa", para
/// o GPS em movimento não refazer o pedido a cada 10 m.
final compareApiOriginProvider = Provider<LatLng?>((ref) {
  final choice = ref.watch(compareOriginProvider);
  return choice.mode == CompareOriginMode.current
      ? ref.watch(nearbyOriginProvider)
      : ref.watch(compareDistanceOriginProvider);
});

/// A morada tem coordenadas? (sem elas a opção não aparece).
final hasAddressPointProvider = Provider<bool>(
  (ref) => ref.watch(_addressPointProvider) != null,
);
