import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/mock/mock_db.dart';
import '../../../core/mock/mock_mappers.dart';
import 'fuel_repository.dart';

/// Combustível sobre o `db.json` — só em `flutter test`.
class MockFuelRepository implements FuelRepository {
  MockFuelRepository(Ref ref) : _map = MockMappers(ref.read(mockDbProvider));

  final MockMappers _map;

  @override
  Future<List<FuelType>> types() async => _map.fuelTypes;

  @override
  Future<List<FuelOffer>> offers(String typeSlug, {LatLng? origin}) async {
    final type = _map.fuelType(typeSlug);
    return [
      for (final s in _map.db.fuelStations)
        if (s.fuelPrices[typeSlug] case final price?)
          FuelOffer(
            market: _map.market(s, origin: origin, summary: true),
            fuelType: type,
            price: MockMappers.money(price),
          ),
    ]..sort((a, b) => a.priceCents.compareTo(b.priceCents));
  }
}
