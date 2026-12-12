import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/features/ai_search/ai_search_client.dart';

void main() {
  group('classificação local de locais de combustível', () {
    test('posto de combustível usa a categoria de posto', () {
      expect(AiSearchClient.classifyPlaceQuery('posto de combustível'), 'posto');
    });

    test('gasolina, diesel e GNV usam a categoria de posto', () {
      expect(AiSearchClient.classifyPlaceQuery('gasolina comum'), 'posto');
      expect(AiSearchClient.classifyPlaceQuery('diesel S10'), 'posto');
      expect(AiSearchClient.classifyPlaceQuery('GNV perto de mim'), 'posto');
      expect(AiSearchClient.filtersForPlaceQuery('gasolina comum'), contains('[\"amenity\"=\"fuel\"]'));
    });

    test('conveniências usam categoria própria e não são confundidas com mercados', () {
      expect(AiSearchClient.classifyPlaceQuery('loja de conveniência perto de mim'), 'conveniencia');
      expect(AiSearchClient.filtersForPlaceQuery('conveniência'), contains('["shop"="convenience"]'));
    });

    test('carregadores elétricos usam a categoria de recarga', () {
      expect(AiSearchClient.classifyPlaceQuery('carregador elétrico'), 'eletrico');
      expect(AiSearchClient.classifyPlaceQuery('estação de recarga'), 'eletrico');
      expect(AiSearchClient.filtersForPlaceQuery('carregador elétrico'), contains('[\"amenity\"=\"charging_station\"]'));
    });
  });

  test('perfil de local preserva coordenadas, telefone e horário', () {
    final place = AiPlace.fromJson({
      'id': 42,
      'name': 'Estação de recarga',
      'kind': 'eletrico',
      'lat': -29.16,
      'lng': -51.18,
      'distance_km': 1.2,
      'address': 'Centro, Caxias do Sul',
      'phone': '+5554999999999',
      'opening_hours': '24/7',
    });

    expect(place.kind, 'eletrico');
    expect(place.point.latitude, -29.16);
    expect(place.point.longitude, -51.18);
    expect(place.phone, '+5554999999999');
    expect(place.openingHours, '24/7');
  });

  test('perfil de posto e conveniência preserva serviços, combustíveis e preços publicados no mapa', () {
    final place = AiPlace.fromJson({
      'id': 77,
      'name': 'Posto Exemplo',
      'kind': 'posto',
      'lat': -29.16,
      'lng': -51.18,
      'distance_km': 2.4,
      'brand': 'Bandeira Exemplo',
      'operator': 'Operador local',
      'website': 'https://example.com',
      'fuel_types': ['Gasolina', 'Diesel S10', 'GNV'],
      'prices': [
        {'type': 'Diesel S10', 'price': 6.19, 'unit': 'L'}
      ],
      'services': ['Loja de conveniência', 'Banheiro'],
    });

    expect(place.brand, 'Bandeira Exemplo');
    expect(place.operator, 'Operador local');
    expect(place.website, 'https://example.com');
    expect(place.fuelTypes, contains('GNV'));
    expect(place.prices.single['price'], 6.19);
    expect(place.services, contains('Loja de conveniência'));
  });

}
