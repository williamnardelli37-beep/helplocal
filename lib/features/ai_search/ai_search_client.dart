import 'resilient_fetch.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'search_ai.dart';
import '../auth/application/auth_controller.dart';

class AiPlace {
  const AiPlace({
    required this.id,
    required this.name,
    required this.kind,
    required this.point,
    required this.distanceKm,
    this.address,
    this.phone,
    this.openingHours,
    this.brand,
    this.operator,
    this.website,
    this.email,
    this.services = const [],
    this.fuelTypes = const [],
    this.prices = const [],
    this.priceStatus,
    this.priceCheckedAt,
  });

  factory AiPlace.fromJson(Map<String, dynamic> j) {
    final rawPrices = j['prices'];
    List<String> strings(dynamic raw) => raw is List
        ? raw.map((value) => value.toString()).where((value) => value.trim().isNotEmpty).toList()
        : const <String>[];
    return AiPlace(
      id: (j['id'] as num?)?.toInt() ?? int.tryParse('${j['id']}') ?? 0,
      name: (j['name'] ?? '').toString(),
      kind: (j['kind'] ?? '').toString(),
      point: LatLng(
        (j['lat'] as num?)?.toDouble() ?? double.tryParse('${j['lat']}') ?? 0,
        (j['lng'] as num?)?.toDouble() ?? double.tryParse('${j['lng']}') ?? 0,
      ),
      distanceKm: (j['distance_km'] as num?)?.toDouble() ??
          double.tryParse('${j['distance_km']}') ?? 0,
      address: j['address']?.toString(),
      phone: j['phone']?.toString(),
      openingHours: j['opening_hours']?.toString(),
      brand: j['brand']?.toString(),
      operator: j['operator']?.toString(),
      website: j['website']?.toString(),
      email: j['email']?.toString(),
      services: strings(j['services']),
      fuelTypes: strings(j['fuel_types']),
      prices: [
        for (final item in (rawPrices is List ? rawPrices : const <dynamic>[]))
          if (item is Map) Map<String, dynamic>.from(item),
      ],
      priceStatus: j['price_status']?.toString(),
      priceCheckedAt: j['price_checked_at']?.toString(),
    );
  }

  final int id;
  final String name;
  final String kind;
  final LatLng point;
  final double distanceKm;
  final String? address;
  final String? phone;
  final String? openingHours;
  final String? brand;
  final String? operator;
  final String? website;
  final String? email;
  final List<String> services;
  final List<String> fuelTypes;
  final List<Map<String, dynamic>> prices;
  final String? priceStatus;
  final String? priceCheckedAt;
}

class AiProduct {
  const AiProduct({required this.id, required this.title, required this.image,
    required this.url, this.price, this.seller, this.source = 'Fonte online', this.verifiedAt, this.catalogProductId});
  factory AiProduct.fromJson(Map<String, dynamic> j) => AiProduct(
    id: (j['id'] ?? '').toString(),
    title: (j['title'] ?? 'Produto').toString(),
    image: j['image']?.toString(), url: j['url']?.toString(),
    price: (j['price'] as num?)?.toDouble() ?? double.tryParse('${j['price']}'),
    seller: j['seller']?.toString(),
    source: (j['source'] ?? 'Fonte online').toString(),
    verifiedAt: j['verified_at']?.toString(),
    catalogProductId: (j['catalog_product_id'] as num?)?.toInt(),
  );
  final String id, title; final String? image, url, seller, verifiedAt;
  final String source; final double? price;
  /// ID real do catálogo HelpLocal quando a oferta veio de uma loja cadastrada.
  final int? catalogProductId;
}

class AiSearchResult {
  const AiSearchResult({required this.places, required this.usedAi, required this.radiusKm, this.answer});
  final List<AiPlace> places; final bool usedAi; final double radiusKm; final String? answer;
}

/// Pesquisa direta no dispositivo. Não depende de servidor de IA separado.
/// A IA local apenas interpreta a intenção; produtos, imagens e preços vêm das fontes.
class AiSearchClient {
  AiSearchClient() : _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 25),
    headers: const {'Accept': 'application/json'},
  ));
  final Dio _dio;

  /// Pesquisa em paralelo nos catálogos públicos disponíveis (Zaffari,
  /// Andreazza e Carrefour). Cada fonte falha isoladamente; Stok Center fica
  /// fora até existir API pública de catálogo pesquisável e verificável.
  /// Preços de e-commerce podem variar por CEP, loja e modalidade de entrega.
  Future<List<AiProduct>> searchProducts(String query, {
    bool interpret = true,
  }) async {
    SearchIntent? intent;
    if (interpret) {
      // O interpretador local é auxiliar: falha de runtime/modelo não pode
      // impedir a consulta aos catálogos oficiais.
      try {
        intent = await SearchAi.instance.understand(query);
      } catch (_) {
        intent = null;
      }
    }
    final q = (intent?.query ?? query).trim();
    if (q.isEmpty) return const [];

    // Catálogos online são consultados sem restringir a cidade do perfil.
    // A disponibilidade física/local é validada separadamente pelos mercados
    // próximos retornados com as coordenadas do dispositivo.

    const providers = <String>['zaffari', 'andreazza', 'carrefour'];
    var failures = 0;
    final responses = await Future.wait(providers.map((provider) async {
      try {
        return await _catalog(provider, q);
      } catch (_) {
        // Falha isolada por supermercado. Não substitui por dados inventados.
        failures++;
        return const <AiProduct>[];
      }
    }));
    // Sem rede ou proxy: mostrar erro em vez de "nenhum resultado".
    if (failures == providers.length) {
      throw StateError('Não foi possível acessar os catálogos. Verifique a internet e tente novamente.');
    }
    final products = <AiProduct>[];
    final seen = <String>{};
    for (final group in responses) {
      for (final product in group) {
        final key = '${_fold(product.title)}|${product.price ?? ''}|${product.source}';
        if (seen.add(key)) products.add(product);
      }
    }
    products.sort((a, b) {
      final relevance = _relevance(q, b.title).compareTo(_relevance(q, a.title));
      if (relevance != 0) return relevance;
      final ap = a.price ?? double.infinity;
      final bp = b.price ?? double.infinity;
      return ap.compareTo(bp);
    });
    return products.take(60).toList(growable: false);
  }

  static final _fetch = ResilientFetch<List<AiProduct>>();

  /// Sem resultado com a frase toda, tenta só as duas primeiras palavras.
  Future<List<AiProduct>> _catalog(String provider, String q) async {
    Future<List<AiProduct>> load(String term) => _fetch.run(
        '$provider|${_fold(term)}',
        () => _searchOfficialCatalog(provider, term));
    final found = await load(q);
    final words = q.split(RegExp(r'\s+'));
    if (found.isNotEmpty || words.length < 3) return found;
    return load(words.take(2).join(' '));
  }

  Future<List<AiProduct>> _searchOfficialCatalog(String provider, String q) async {
    final Uri uri;
    if (kIsWeb) {
      const proxyBase = String.fromEnvironment('ZAFFARI_PROXY_URL');
      if (proxyBase.isEmpty) {
        throw StateError('Proxy local dos catálogos não foi iniciado. Execute ./run_app.sh.');
      }
      // "/" = mesmo endereço do site (publicação no Cloudflare).
      final base = proxyBase == '/' ? '' : proxyBase;
      uri = Uri.base
          .resolve('$base/api/products/search')
          .replace(queryParameters: {'provider': provider, 'q': q});
    } else {
      final hosts = <String, String>{
        'zaffari': 'www.zaffari.com.br',
        'andreazza': 'ecommerce.superandreazza.com.br',
        'carrefour': 'newsitefood.cloud.carrefour.com.br',
      };
      final host = hosts[provider];
      if (host == null) return const [];
      uri = Uri.parse('https://$host/api/catalog_system/pub/products/search/${Uri.encodeComponent(q)}?_from=0&_to=49');
    }
    final response = await _dio.getUri<dynamic>(uri, options: Options(
      headers: const {'Accept': 'application/json'},
      responseType: ResponseType.json,
      validateStatus: (status) => status != null && status >= 200 && status < 300,
    ));
    dynamic rawProducts = response.data;
    if (rawProducts is Map) rawProducts = rawProducts['products'];
    if (rawProducts is! List) return const [];
    const labels = <String, String>{
      'zaffari': 'Zaffari',
      'andreazza': 'Andreazza',
      'carrefour': 'Carrefour',
    };
    const hosts = <String, String>{
      'zaffari': 'www.zaffari.com.br',
      'andreazza': 'ecommerce.superandreazza.com.br',
      'carrefour': 'newsitefood.cloud.carrefour.com.br',
    };
    final host = hosts[provider];
    final label = labels[provider];
    // Não há endpoint público de busca geral do Stok Center validado; por isso
    // ele não entra na lista providers e nunca recebe preços fabricados.
    if (host == null || label == null) return const [];
    final products = <AiProduct>[];
    for (final raw in rawProducts) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      final title = (item['productName'] ?? '').toString().trim();
      final brand = (item['brand'] ?? '').toString().trim();
      if (title.isEmpty || _relevance(q, '$title $brand') < .50) continue;
      final skuItems = item['items'];
      if (skuItems is! List || skuItems.isEmpty || skuItems.first is! Map) continue;
      final sku = Map<String, dynamic>.from(skuItems.first as Map);
      final images = sku['images'];
      final imageUrl = images is List && images.isNotEmpty && images.first is Map
          ? (images.first as Map)['imageUrl'] : null;
      double? price;
      final sellers = sku['sellers'];
      if (sellers is List) {
        for (final seller in sellers) {
          if (seller is! Map) continue;
          final offer = seller['commertialOffer'];
          if (offer is! Map) continue;
          final priceRaw = offer['Price'];
          final availableRaw = offer['AvailableQuantity'];
          final available = availableRaw is num ? availableRaw.toInt() : int.tryParse(availableRaw?.toString() ?? '') ?? 0;
          if (priceRaw is num && priceRaw > 0 && available > 0) { price = priceRaw.toDouble(); break; }
        }
      }
      final link = item['link']?.toString().trim();
      Uri? productUrl;
      if (link != null && link.isNotEmpty) {
        final candidate = Uri.tryParse(link.startsWith('http') ? link : 'https://$host${link.startsWith('/') ? '' : '/'}$link');
        if (candidate != null && candidate.scheme == 'https' && candidate.host == host) productUrl = candidate;
      }
      products.add(AiProduct(
        id: '$provider-${item['productId'] ?? sku['itemId'] ?? products.length}',
        title: title,
        image: _officialImageForProvider(imageUrl, provider),
        url: productUrl?.toString(),
        price: price,
        seller: brand.isEmpty ? label : brand,
        source: '$label • catálogo online',
        verifiedAt: DateTime.now().toUtc().toIso8601String(),
      ));
    }
    return products;
  }

  String? _officialImageForProvider(dynamic value, String provider) {
    if (value == null) return null;
    final uri = Uri.tryParse(value.toString());
    if (uri == null || uri.scheme != 'https') return null;
    final allowed = <String, List<String>>{
      'zaffari': ['zaffari.com.br', 'vteximg.com.br'],
      'andreazza': ['superandreazza.com.br', 'vteximg.com.br'],
      'carrefour': ['carrefour.com.br', 'vteximg.com.br'],
    }[provider] ?? const <String>[];
    if (!allowed.any((domain) => uri.host == domain || uri.host.endsWith('.$domain'))) return null;
    return uri.toString();
  }

  Future<AiSearchResult> search(String query, LatLng origin, {double radiusKm = 8, bool useAi = true}) async {
    // Reutiliza o classificador local leve já usado pelo HelpLocal; a descoberta
    // dos estabelecimentos continua vindo dos dados geográficos do OpenStreetMap.
    final intent = useAi ? await SearchAi.instance.understand(query) : null;
    final q = _fold(intent?.query ?? query);
    // A classificação da frase original protege categorias específicas
    // (ex.: conveniência e carregadores) de qualquer normalização do modelo.
    final originalKind = classifyPlaceQuery(query);
    final kind = originalKind == 'supermercado' ? classifyPlaceQuery(q) : originalKind;
    final filters = List<String>.of(_filters[kind] ?? _filters['supermercado']!);
    final safeRadiusKm = radiusKm.clamp(1, 50).toDouble();
    final around = (safeRadiusKm * 1000).round();
    // Postos que também informam recarga elétrica no OpenStreetMap.
    if (kind == 'eletrico') filters.add('["amenity"="fuel"]["fuel:electricity"="yes"]');
    final clauses = <String>[];
    for (final filter in filters) {
      for (final element in ['node', 'way', 'relation']) {
        clauses.add('$element$filter(around:$around,${origin.latitude},${origin.longitude});');
      }
    }
    final overpassQuery = '[out:json][timeout:30];(${clauses.join()});out center 250;';
    final errors = <String>[];
    for (final endpoint in ['https://overpass-api.de/api/interpreter', 'https://overpass.kumi.systems/api/interpreter']) {
      try {
        final response = await _dio.post(endpoint,
          data: {'data': overpassQuery},
          options: Options(contentType: Headers.formUrlEncodedContentType, receiveTimeout: const Duration(seconds: 35)));
        // Alguns endpoints/proxies devolvem JSON como String em vez de Map.
        // Decodificar explicitamente evita o TypeError observado em produção.
        final dynamic payload = response.data is String
            ? jsonDecode(response.data as String)
            : response.data;
        if (payload is! Map) {
          throw const FormatException('Resposta inválida do serviço de mapas.');
        }
        final dynamic rawElements = payload['elements'];
        if (rawElements is! List) {
          throw const FormatException('O serviço de mapas não retornou uma lista de locais.');
        }
        final elements = rawElements;
        final places = <AiPlace>[]; final seen = <String>{};
        for (final raw in elements) {
          if (raw is! Map) continue;
          final e = Map<String, dynamic>.from(raw);
          final centerRaw = e['center'];
          final center = centerRaw is Map ? Map<String, dynamic>.from(centerRaw) : e;
          if (center['lat'] is! num || center['lon'] is! num) continue;
          final tagsRaw = e['tags'];
          final tags = tagsRaw is Map ? Map<String, dynamic>.from(tagsRaw) : <String, dynamic>{};
          final rawName = (tags['name'] ?? tags['brand'] ?? tags['operator'] ?? '').toString().trim();
          // Pontos sem nome continuam úteis: a posição e o endereço podem
          // ser suficientes para abrir a rota no mapa.
          final name = rawName.isNotEmpty
              ? rawName
              : (kind == 'eletrico' ? 'Carregador elétrico' : kind == 'conveniencia' ? 'Conveniência sem nome' : 'Posto sem nome');
          final lat = (center['lat'] as num).toDouble(); final lng = (center['lon'] as num).toDouble();
          final key = '$name-${lat.toStringAsFixed(4)}-${lng.toStringAsFixed(4)}';
          if (!seen.add(key)) continue;
          final street = [tags['addr:street'], tags['addr:housenumber']].where((v) => v != null && v.toString().isNotEmpty).join(' ');
          final address = [street, tags['addr:place'] ?? tags['addr:suburb'], tags['addr:city'] ?? tags['addr:municipality'], tags['addr:postcode']].where((v) => v != null && v.toString().isNotEmpty).join(', ');
          final prices = _fuelPrices(tags);
          final fuelTypes = _fuelTypes(tags);
          if (kind == 'eletrico' && tags['access'] == 'private') continue;
          final services = [
            if (kind == 'eletrico') ..._chargerDetails(tags),
            ..._placeServices(tags),
          ];
          final website = _https(tags['contact:website'] ?? tags['website']);
          places.add(AiPlace(
            id: (e['id'] as num?)?.toInt() ?? places.length,
            name: name,
            kind: kind,
            point: LatLng(lat, lng),
            distanceKm: _distance(origin.latitude, origin.longitude, lat, lng),
            address: address.isEmpty ? null : address,
            phone: (tags['phone'] ?? tags['contact:phone'])?.toString(),
            openingHours: tags['opening_hours']?.toString(),
            brand: tags['brand']?.toString(),
            operator: tags['operator']?.toString(),
            website: website,
            email: (tags['email'] ?? tags['contact:email'])?.toString(),
            services: services,
            fuelTypes: fuelTypes,
            prices: prices,
          ));
        }
        places.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
        return AiSearchResult(places: places.take(80).toList(), usedAi: intent?.usedModel ?? false, radiusKm: safeRadiusKm);
      } catch (e) { errors.add('$endpoint: $e'); }
    }
    throw Exception('Serviços de mapas indisponíveis. ${errors.join(' | ')}');
  }

  static const Map<String, List<String>> _filters = {
    'supermercado': ['["shop"="supermarket"]','["shop"="convenience"]','["shop"="wholesale"]'],
    'mercado': ['["shop"="supermarket"]','["shop"="convenience"]','["shop"="greengrocer"]'],
    'posto': ['["amenity"="fuel"]'],
    'conveniencia': ['["shop"="convenience"]'],
    'eletrico': ['["amenity"="charging_station"]'],
    'farmacia': ['["amenity"="pharmacy"]'],
    'padaria': ['["shop"="bakery"]'], 'acougue': ['["shop"="butcher"]'],
    'hortifruti': ['["shop"="greengrocer"]'],
    'restaurante': ['["amenity"="restaurant"]','["amenity"="fast_food"]'],
  };
  static List<String> filtersForPlaceQuery(String query) {
    final kind = classifyPlaceQuery(query);
    return List<String>.unmodifiable(_filters[kind] ?? _filters['supermercado']!);
  }

  static String classifyPlaceQuery(String query) {
    final q = _fold(query);
    for (final entry in {'carregador':'eletrico','recarga':'eletrico','eletrico':'eletrico','veiculo eletrico':'eletrico','posto':'posto','gasolina':'posto','diesel':'posto','gnv':'posto','combustivel':'posto','conveniencia':'conveniencia','loja de conveniencia':'conveniencia','loja conveniencia':'conveniencia','farmacia':'farmacia','padaria':'padaria','acougue':'acougue','hortifruti':'hortifruti','restaurante':'restaurante','supermercado':'supermercado','mercado':'mercado'}.entries) {
      if (q.contains(entry.key)) return entry.value;
    }
    return 'supermercado';
  }
  static List<Map<String, dynamic>> _fuelPrices(Map<String, dynamic> tags) {
    const keys = <String, String>{
      'fuel:octane_95:price': 'Gasolina (95 octanas)',
      'fuel:octane_98:price': 'Gasolina premium (98 octanas)',
      'fuel:diesel:price': 'Diesel',
      'fuel:diesel_s10:price': 'Diesel S10',
      'fuel:CNG:price': 'GNV',
      'fuel:cng:price': 'GNV',
      'fuel:LPG:price': 'GLP',
    };
    final result = <Map<String, dynamic>>[];
    for (final entry in keys.entries) {
      final raw = tags[entry.key];
      if (raw == null) continue;
      final value = raw.toString().trim().replaceAll(',', '.');
      final parsed = double.tryParse(value.replaceAll(RegExp(r'[^0-9.]'), ''));
      if (parsed == null || parsed <= 0 || parsed > 100) continue;
      result.add({'type': entry.value, 'price': parsed, 'unit': 'L'});
    }
    return result;
  }

  static List<String> _fuelTypes(Map<String, dynamic> tags) {
    const keys = <String, String>{
      'fuel:octane_95': 'Gasolina',
      'fuel:octane_98': 'Gasolina premium',
      'fuel:diesel': 'Diesel',
      'fuel:diesel_s10': 'Diesel S10',
      'fuel:CNG': 'GNV',
      'fuel:cng': 'GNV',
      'fuel:LPG': 'GLP',
      'fuel:lpg': 'GLP',
    };
    return [
      for (final entry in keys.entries)
        if (['yes', 'true', '1'].contains(tags[entry.key]?.toString().toLowerCase()))
          entry.value,
    ].toSet().toList();
  }

  static List<String> _chargerDetails(Map<String, dynamic> tags) {
    const sockets = {
      'socket:type2': 'Tipo 2',
      'socket:type2_combo': 'CCS2',
      'socket:chademo': 'CHAdeMO',
      'socket:type1': 'Tipo 1',
      'socket:tesla_supercharger': 'Tesla',
    };
    return [
      for (final e in sockets.entries)
        if (tags[e.key] != null && tags[e.key] != 'no')
          tags['${e.key}:output'] == null
              ? e.value
              : '${e.value} ${tags['${e.key}:output']}',
      if (tags['fee'] == 'no') 'Gratuito',
      if (tags['fee'] == 'yes') 'Pago',
    ];
  }

  static List<String> _placeServices(Map<String, dynamic> tags) {
    const checks = <String, String>{
      'atm': 'Caixa eletrônico',
      'toilets': 'Banheiro',
      'shower': 'Chuveiro',
      'car_wash': 'Lava-rápido',
      'compressed_air': 'Calibrador de pneus',
      'vacuum_cleaner': 'Aspirador',
      'shop': 'Loja de conveniência',
      'payment:cash': 'Dinheiro',
      'payment:debit_cards': 'Cartão de débito',
      'payment:credit_cards': 'Cartão de crédito',
      'payment:contactless': 'Pagamento por aproximação',
      'wheelchair': 'Acessibilidade',
    };
    final result = <String>[
      for (final entry in checks.entries)
        if (entry.key == 'shop'
            ? tags[entry.key]?.toString() == 'convenience'
            : ['yes', 'true', '1'].contains(tags[entry.key]?.toString().toLowerCase()))
          entry.value,
    ];
    const sockets = <String, String>{
      'socket:type2': 'Conector Tipo 2',
      'socket:ccs': 'Conector CCS',
      'socket:chademo': 'Conector CHAdeMO',
      'socket:tesla_supercharger': 'Tesla Supercharger',
      'socket:type1': 'Conector Tipo 1',
      'socket:schuko': 'Tomada Schuko',
    };
    for (final entry in sockets.entries) {
      final value = tags[entry.key]?.toString().toLowerCase();
      if (value != null && value.isNotEmpty && value != 'no' && value != '0') {
        result.add(entry.value);
      }
    }
    final output = tags['charging_station:output'] ?? tags['output'];
    if (output != null && output.toString().trim().isNotEmpty) {
      result.add('Potência: ${output.toString()}');
    }
    final capacity = tags['capacity'];
    if (capacity != null && capacity.toString().trim().isNotEmpty) {
      result.add('Vagas: ${capacity.toString()}');
    }
    if (tags['fee'] != null) {
      result.add(tags['fee'].toString() == 'no' ? 'Sem tarifa informada' : 'Tarifa pode ser cobrada');
    }
    return result.toSet().toList();
  }

  static String? _https(dynamic value) {
    if (value == null) return null;
    var s = value.toString().trim();
    if (s.startsWith('//')) s = 'https:$s';
    if (s.startsWith('http://')) s = 'https://${s.substring(7)}';
    return Uri.tryParse(s)?.scheme == 'https' ? s : null;
  }
  static String _fold(String s) => s.toLowerCase().replaceAll('á','a').replaceAll('à','a').replaceAll('ã','a').replaceAll('â','a').replaceAll('é','e').replaceAll('ê','e').replaceAll('í','i').replaceAll('ó','o').replaceAll('ô','o').replaceAll('õ','o').replaceAll('ú','u').replaceAll('ç','c').replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  static double _relevance(String query, String title) {
    final q = _fold(query); final t = _fold(title);
    if (q.isEmpty || t.isEmpty) return 0;
    if (t.contains(q)) return 1;
    final tokens = q.split(' ').where((x) => x.length > 1).toList();
    if (tokens.isEmpty) return 0;
    final words = t.split(' ').toSet();
    return tokens.where(words.contains).length / tokens.length;
  }
  static double _distance(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0; final dLat = _rad(lat2-lat1); final dLon = _rad(lon2-lon1);
    final a = math.sin(dLat/2)*math.sin(dLat/2) + math.cos(_rad(lat1))*math.cos(_rad(lat2))*math.sin(dLon/2)*math.sin(dLon/2);
    return 2*r*math.asin(math.sqrt(a));
  }
  static double _rad(double d) => d * math.pi / 180;
}

final aiSearchClientProvider = Provider<AiSearchClient>((ref) => AiSearchClient());
final aiProductSearchProvider = FutureProvider.family<List<AiProduct>, String>(
  (ref, query) => ref.watch(aiSearchClientProvider).searchProducts(query),
);
