import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

/// Base fictícia de Caxias do Sul (`test/fixtures/db.json`).
///
/// Gerada por `tool/generate_mock_db.py` — editar lá e regenerar; nunca
/// editar o JSON à mão. **Só é usada pelos `Mock*Repository` em
/// `flutter test`** e como seed do backend; a app real fala com a API.
class MockDb {
  const MockDb({
    required this.users,
    required this.markets,
    required this.fuelStations,
    required this.fuelTypes,
    required this.products,
    required this.banners,
    required this.notifications,
    required this.searchHistory,
  });

  final List<MockUser> users;
  final List<MockMarket> markets;
  final List<MockMarket> fuelStations;
  final List<MockFuelType> fuelTypes;
  final List<MockProduct> products;
  final List<MockBanner> banners;
  final List<MockNotification> notifications;
  final List<String> searchHistory;

  /// Faz parse do JSON bruto. Os testes leem o ficheiro com `dart:io`
  /// e injectam via override do [mockDbProvider].
  static MockDb parse(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return MockDb(
      users: [
        for (final u in json['users'] as List)
          MockUser.fromJson(u as Map<String, dynamic>),
      ],
      markets: [
        for (final m in json['markets'] as List)
          MockMarket.fromJson(m as Map<String, dynamic>),
      ],
      fuelStations: [
        for (final s in json['fuelStations'] as List)
          MockMarket.fromJson(s as Map<String, dynamic>),
      ],
      fuelTypes: [
        for (final f in json['fuelTypes'] as List)
          MockFuelType.fromJson(f as Map<String, dynamic>),
      ],
      products: [
        for (final p in json['products'] as List)
          MockProduct.fromJson(p as Map<String, dynamic>),
      ],
      banners: [
        for (final b in json['banners'] as List)
          MockBanner.fromJson(b as Map<String, dynamic>),
      ],
      notifications: [
        for (final n in json['notifications'] as List)
          MockNotification.fromJson(n as Map<String, dynamic>),
      ],
      searchHistory: [
        for (final s in json['searchHistory'] as List) s as String,
      ],
    );
  }

  MockUser? userByCpf(String cpf) {
    final digits = cpf.replaceAll(RegExp(r'\D'), '');
    for (final u in users) {
      if (u.cpf == digits) return u;
    }
    return null;
  }

  MockProduct? productById(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }
}

class MockUser {
  const MockUser({
    required this.id,
    required this.name,
    required this.cpf,
    required this.email,
    required this.whatsapp,
    required this.gender,
    required this.birthDate,
    required this.password,
    required this.address,
  });

  factory MockUser.fromJson(Map<String, dynamic> json) => MockUser(
        id: json['id'] as String,
        name: json['name'] as String,
        cpf: json['cpf'] as String,
        email: json['email'] as String,
        whatsapp: json['whatsapp'] as String,
        gender: json['gender'] as String,
        birthDate: json['birthDate'] as String,
        password: json['password'] as String,
        address: MockAddress.fromJson(json['address'] as Map<String, dynamic>),
      );

  final String id;
  final String name;

  /// Apenas dígitos.
  final String cpf;
  final String email;
  final String whatsapp;
  final String gender;
  final String birthDate;

  /// Em claro porque isto é uma base de dados fictícia de desenvolvimento.
  final String password;
  final MockAddress address;

  String get firstName => name.split(' ').first;
}

class MockAddress {
  const MockAddress({
    required this.street,
    required this.number,
    required this.district,
    required this.city,
    required this.state,
    required this.cep,
    required this.location,
  });

  factory MockAddress.fromJson(Map<String, dynamic> json) => MockAddress(
        street: json['street'] as String,
        number: json['number'] as String,
        district: json['district'] as String,
        city: json['city'] as String,
        state: json['state'] as String,
        cep: json['cep'] as String,
        location: LatLng(
          (json['lat'] as num?)?.toDouble() ?? 0,
          (json['lng'] as num?)?.toDouble() ?? 0,
        ),
      );

  final String street;
  final String number;
  final String district;
  final String city;
  final String state;
  final String cep;
  final LatLng location;

  String get short => '$street, $number - $city ($state)';
}

/// Mercado ou posto de combustível.
class MockMarket {
  const MockMarket({
    required this.id,
    required this.name,
    required this.tradeName,
    required this.type,
    required this.address,
    required this.phone,
    required this.location,
    required this.weekdayHours,
    required this.sundayHours,
    required this.rating,
    required this.ratingCount,
    required this.pricesUpdatedMinutesAgo,
    required this.productPrices,
    required this.fuelPrices,
  });

  factory MockMarket.fromJson(Map<String, dynamic> json) {
    final hours = json['hours'] as Map<String, dynamic>;
    final loc = json['location'] as Map<String, dynamic>;
    return MockMarket(
      id: json['id'] as String,
      name: json['name'] as String,
      tradeName: json['tradeName'] as String,
      type: json['type'] as String,
      address: json['address'] as String,
      phone: json['phone'] as String,
      location: LatLng(
        (loc['lat'] as num?)?.toDouble() ?? 0,
        (loc['lng'] as num?)?.toDouble() ?? 0,
      ),
      weekdayHours: hours['weekdays'] as String,
      sundayHours: hours['sunday'] as String,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      pricesUpdatedMinutesAgo: (json['pricesUpdatedMinutesAgo'] as num?)?.toInt() ?? 0,
      productPrices: {
        for (final e in
            ((json['productPrices'] as Map<String, dynamic>?) ?? {}).entries)
          e.key: (e.value as num?)?.toDouble() ?? 0,
      },
      fuelPrices: {
        for (final e in
            ((json['fuelPrices'] as Map<String, dynamic>?) ?? {}).entries)
          e.key: (e.value as num?)?.toDouble() ?? 0,
      },
    );
  }

  final String id;
  final String name;
  final String tradeName;

  /// `market` ou `fuelStation`.
  final String type;
  final String address;
  final String phone;
  final LatLng location;
  final String weekdayHours;
  final String sundayHours;
  final double rating;
  final int ratingCount;
  final int pricesUpdatedMinutesAgo;

  /// productId → preço (vazio em postos).
  final Map<String, double> productPrices;

  /// fuelTypeId → preço/L (vazio em mercados).
  final Map<String, double> fuelPrices;

  /// Total do carrinho neste mercado; ignora produtos sem preço.
  double cartTotal(Map<String, int> quantities) {
    var total = 0.0;
    for (final e in quantities.entries) {
      final price = productPrices[e.key];
      if (price != null) total += price * e.value;
    }
    return total;
  }

  double distanceKmFrom(LatLng origin) =>
      const Distance().as(LengthUnit.Kilometer, origin, location);
}

class MockFuelType {
  const MockFuelType({required this.id, required this.name});

  factory MockFuelType.fromJson(Map<String, dynamic> json) =>
      MockFuelType(id: json['id'] as String, name: json['name'] as String);

  final String id;
  final String name;
}

class MockProduct {
  const MockProduct({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.unit,
    required this.ean,
  });

  factory MockProduct.fromJson(Map<String, dynamic> json) => MockProduct(
        id: json['id'] as String,
        name: json['name'] as String,
        brand: json['brand'] as String,
        category: json['category'] as String,
        unit: json['unit'] as String,
        ean: json['ean'] as String,
      );

  final String id;
  final String name;
  final String brand;
  final String category;
  final String unit;
  final String ean;
}

class MockBanner {
  const MockBanner({required this.id, required this.title, required this.tag});

  factory MockBanner.fromJson(Map<String, dynamic> json) => MockBanner(
        id: json['id'] as String,
        title: json['title'] as String,
        tag: json['tag'] as String,
      );

  final String id;
  final String title;
  final String tag;
}

class MockNotification {
  const MockNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.minutesAgo,
  });

  factory MockNotification.fromJson(Map<String, dynamic> json) =>
      MockNotification(
        id: json['id'] as String,
        type: json['type'] as String,
        title: json['title'] as String,
        minutesAgo: (json['minutesAgo'] as num?)?.toInt() ?? 0,
      );

  final String id;
  final String type;
  final String title;
  final int minutesAgo;
}

/// Injectado **apenas** pelos testes (`ProviderScope.overrides`); a app
/// nunca carrega dados locais.
final mockDbProvider = Provider<MockDb>((ref) => throw StateError(
    'mockDbProvider só é injectado nos testes — a app fala com a API'));
