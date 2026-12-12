import 'package:latlong2/latlong.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Género no fio da API — nunca a label localizada.
enum Gender {
  female,
  male,
  other,
  unspecified;

  String get apiValue => name;

  static Gender? fromApi(String? value) {
    if (value == null) return null;
    for (final g in values) {
      if (g.apiValue == value) return g;
    }
    return null;
  }

  String label(AppLocalizations l10n) => switch (this) {
        Gender.female => l10n.genderFemale,
        Gender.male => l10n.genderMale,
        Gender.other => l10n.genderOther,
        Gender.unspecified => l10n.genderNotSay,
      };
}

/// Morada do utilizador — existe sempre, campos nulos quando desconhecidos.
class Address {
  const Address({
    this.street,
    this.number,
    this.district,
    this.city,
    this.state,
    this.cep,
    this.lat,
    this.lng,
    this.formatted,
  });

  factory Address.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const Address();
    return Address(
      street: json['street'] as String?,
      number: json['number']?.toString(),
      district: json['district'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      cep: json['cep'] as String?,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      formatted: json['formatted'] as String?,
    );
  }

  final String? street;
  final String? number;
  final String? district;
  final String? city;
  final String? state;
  final String? cep;
  final double? lat;
  final double? lng;

  /// Morada já formatada pelo servidor (recurso `market`).
  final String? formatted;

  /// Texto para mostrar: o formatado do servidor ou o [short] local.
  String get display => formatted ?? short;

  LatLng? get latLng => lat == null || lng == null ? null : LatLng(lat!, lng!);

  /// `Rua X, 400 - Caxias do Sul (RS)`, omitindo o que for nulo.
  String get short {
    final line = [
      if (street != null && street!.isNotEmpty)
        number == null || number!.isEmpty ? street! : '$street, $number',
    ].join();
    final place = [
      if (city != null && city!.isNotEmpty) city!,
      if (state != null && state!.isNotEmpty) '($state)',
    ].join(' ');
    return [if (line.isNotEmpty) line, if (place.isNotEmpty) place]
        .join(' - ');
  }

  Map<String, dynamic> toJson() => {
        'street': street,
        'number': number,
        'district': district,
        'city': city,
        'state': state,
        'cep': cep,
        'lat': lat,
        'lng': lng,
        'formatted': ?formatted,
      };
}

/// Recurso `user` do contrato (`docs/auth-contract.md`).
const _sentinel = Object();

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.cpf,
    required this.address,
    this.emailVerifiedAt,
    this.birthDate,
    this.gender,
    this.role = 'consumer',
    this.status = 'active',
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String,
        email: json['email'] as String,
        emailVerifiedAt: json['email_verified_at'] == null
            ? null
            : DateTime.parse(json['email_verified_at'] as String),
        phone: json['phone'] as String? ?? '',
        cpf: json['cpf'] as String? ?? '',
        birthDate: json['birth_date'] as String?,
        gender: Gender.fromApi(json['gender'] as String?),
        role: json['role'] as String? ?? 'consumer',
        status: json['status'] as String? ?? 'active',
        address: Address.fromJson(json['address'] as Map<String, dynamic>?),
      );

  final int id;
  final String name;
  final String email;
  final DateTime? emailVerifiedAt;

  /// Dígitos com DDI: `5554999110001`.
  final String phone;

  /// 11 dígitos.
  final String cpf;

  /// `yyyy-MM-dd`.
  final String? birthDate;
  final Gender? gender;
  final String role;
  final String status;
  final Address address;

  String get firstName => name.trim().split(' ').first;
  bool get emailVerified => emailVerifiedAt != null;

  User copyWith({
    String? name,
    String? phone,
    String? birthDate,
    Object? gender = _sentinel,
    Address? address,
    DateTime? emailVerifiedAt,
  }) =>
      User(
        id: id,
        name: name ?? this.name,
        email: email,
        emailVerifiedAt: emailVerifiedAt ?? this.emailVerifiedAt,
        phone: phone ?? this.phone,
        cpf: cpf,
        birthDate: birthDate ?? this.birthDate,
        gender: gender == _sentinel ? this.gender : gender as Gender?,
        role: role,
        status: status,
        address: address ?? this.address,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'email_verified_at': emailVerifiedAt?.toIso8601String(),
        'phone': phone,
        'cpf': cpf,
        'birth_date': birthDate,
        'gender': gender?.apiValue,
        'role': role,
        'status': status,
        'address': address.toJson(),
      };
}
