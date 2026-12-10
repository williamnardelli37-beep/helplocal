import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../map/application/nearby_origin.dart';
import '../data/fuel_repository.dart';

final fuelTypesProvider = FutureProvider<List<FuelType>>(
    (ref) => ref.watch(fuelRepositoryProvider).types());

/// Postos por preço/L para um combustível (slug).
final fuelOffersProvider =
    FutureProvider.autoDispose.family<List<FuelOffer>, String>((ref, slug) => ref
        .watch(fuelRepositoryProvider)
        .offers(slug, origin: ref.watch(nearbyOriginProvider)));
