import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../map/application/location_controller.dart';
import '../map/application/gps_service.dart';
import '../map/application/map_limits.dart';
import '../map/application/nearby_origin.dart';
import '../cart/application/cart_controller.dart';
import '../catalog/domain/product.dart';
import '../markets/data/markets_repository.dart';
import '../markets/domain/market.dart';
import '../../core/router/app_router.dart';
import 'ai_search_client.dart';

/// Busca unificada: produtos anunciados online + lojas físicas próximas.
class AiSearchScreen extends ConsumerStatefulWidget {
  const AiSearchScreen({super.key});

  @override
  ConsumerState<AiSearchScreen> createState() => _AiSearchScreenState();
}

class _AiSearchScreenState extends ConsumerState<AiSearchScreen> {
  final _input = TextEditingController();
  final _map = MapController();
  LatLng? _origin;
  AiSearchResult? _result;
  AiPlace? _selected;
  List<AiProduct> _products = const [];
  bool _loading = false;
  Future<bool>? _gpsRequest;
  String? _error;
  String _aiStatus = 'Busca ao vivo • classificação local leve';
  String _tab = 'produtos';

  static const _suggestions = [
    'arroz 5kg', 'leite integral', 'café', 'óleo de soja', 'supermercado perto de mim',
  ];

  LatLng get _center =>
      _origin ?? ref.read(exactOriginProvider) ?? MapLimits.fallbackCenter;

  @override
  void initState() {
    super.initState();
    // Solicita localização ao entrar na busca para conseguir listar
    // mercados próximos sem depender de uma cidade digitada manualmente.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ensureGps();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<bool> _ensureGps() async {
    final pending = _gpsRequest ??= _activateGps();
    try {
      return await pending;
    } finally {
      if (identical(_gpsRequest, pending)) _gpsRequest = null;
    }
  }

  Future<bool> _activateGps() async {
    try {
      final ok = await ref.read(mapLocationProvider.notifier).startTracking();
      final p = ref.read(mapLocationProvider).value?.point;
      if (!mounted) return false;
      if (ok && p != null) {
        setState(() => _origin = p);
        _map.move(p, 14);
        return true;
      }
    } catch (_) {
      // Permissão, GPS ou navegador indisponível: a tela continua utilizável.
    }
    return false;
  }

  Future<void> _useGps() async {
    final ok = await _ensureGps();
    if (!mounted || ok) return;
    final gps = ref.read(gpsServiceProvider);
    GpsAccess access;
    try {
      access = await gps.access();
    } catch (_) {
      access = GpsAccess.denied;
    }
    if (!mounted) return;
    final needsSettings = access == GpsAccess.deniedForever ||
        access == GpsAccess.serviceOff;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(access == GpsAccess.serviceOff
          ? 'A localização do aparelho está desligada.'
          : 'Permita que o HelpLocal acesse sua localização para encontrar mercados próximos.'),
      action: needsSettings
          ? SnackBarAction(
              label: 'Configurar',
              onPressed: () { gps.openSettings(access); },
            )
          : null,
    ));
  }

  Future<void> _search([String? text]) async {
    final q = (text ?? _input.text).trim();
    if (q.isEmpty || _loading) return;
    _input.text = q;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _selected = null;
      _tab = 'produtos';
    });
    try {
      final client = ref.read(aiSearchClientProvider);
      final wantsPlaces = _isPlaceQuery(q);
      var origin = _origin ?? ref.read(exactOriginProvider);
      if (origin == null) {
        final hasGps = await _ensureGps();
        if (hasGps) origin = _origin;
      }
      if (wantsPlaces && origin == null) {
        throw Exception('Para localizar mercados próximos, permita o acesso à localização e deixe o GPS do aparelho ligado.');
      }
      if (mounted) {
        setState(
            () => _aiStatus = 'Busca ao vivo • produtos e mercados próximos');
      }
      AiSearchResult? places;
      List<Market> nearbyMarkets = const [];
      List<AiProduct> products = const [];
      Object? placesError;
      Object? productsError;

      Future<void> loadPlaces() async {
        if (origin == null) return;
        try {
          // Primeiro usa os mercados cadastrados no HelpLocal, com endereço
          // e coordenadas verificadas pelo próprio serviço da aplicação.
          try {
            nearbyMarkets = await ref.read(marketsRepositoryProvider).nearby(
                  origin!,
                  radiusKm: 15,
                  type: MarketType.market,
                );
          } catch (_) {
            nearbyMarkets = const [];
          }
          if (nearbyMarkets.isNotEmpty) {
            places = AiSearchResult(
              places: [
                for (final market in nearbyMarkets)
                  AiPlace(
                    id: market.id,
                    name: market.tradeName,
                    kind: 'supermercado',
                    point: market.location,
                    distanceKm: market.distanceFrom(origin!) ?? 0,
                    address: market.address.display.isEmpty
                        ? null
                        : market.address.display,
                    phone: market.phone,
                  ),
              ],
              usedAi: false,
              radiusKm: 15,
            );
            return;
          }
          // Fallback para mercados mapeados no OpenStreetMap quando ainda
          // não há estabelecimentos cadastrados no diretório HelpLocal.
          places = await client.search(
            wantsPlaces ? q : 'supermercado perto de mim',
            origin!,
          );
        } catch (error) {
          placesError = error;
        }
      }

      Future<List<AiProduct>> loadMarketProducts() async {
        if (nearbyMarkets.isEmpty) return const [];
        final repository = ref.read(marketsRepositoryProvider);
        final groups = await Future.wait(nearbyMarkets.take(12).map((market) async {
          try {
            final page = await repository.prices(
              market.id,
              q: q,
              sort: 'price',
            );
            return [
              for (final offer in page.items)
                AiProduct(
                  id: 'market-${market.id}-${offer.product.id}',
                  title: offer.product.name,
                  image: offer.product.imageUrl,
                  url: null,
                  price: double.tryParse(offer.price),
                  seller: market.tradeName,
                  source: '${market.tradeName} • loja física',
                  verifiedAt: offer.updatedAt?.toUtc().toIso8601String(),
                  catalogProductId: offer.product.id,
                ),
            ];
          } catch (_) {
            return const <AiProduct>[];
          }
        }));
        return [for (final group in groups) ...group];
      }

      Future<void> loadProducts() async {
        try {
          products = await client.searchProducts(q, interpret: false);
        } catch (error) {
          productsError = error;
        }
      }

      // Ao pesquisar um produto, consulta em paralelo os catálogos e os
      // supermercados próximos. Assim a aba de lojas não fica vazia e o
      // utilizador vê onde pode procurar fisicamente o produto.
      if (wantsPlaces) {
        await loadPlaces();
      } else {
        await Future.wait([loadProducts(), loadPlaces()]);
        final localOffers = await loadMarketProducts();
        products = [...localOffers, ...products];
      }
      if (!mounted) return;
      if (wantsPlaces && places == null) {
        throw Exception('Não foi possível consultar mercados próximos. '
            'Verifique a localização e a conexão. ${placesError ?? ''}');
      }
      if (!wantsPlaces && productsError != null) {
        throw Exception('Não foi possível consultar o catálogo oficial da sua cidade: $productsError');
      }
      setState(() {
        _result = places;
        products.sort((a, b) {
          if (a.price == null && b.price == null) return a.title.compareTo(b.title);
          if (a.price == null) return 1;
          if (b.price == null) return -1;
          return a.price!.compareTo(b.price!);
        });
        _products = products;
        if (products.isEmpty && places?.places.isNotEmpty == true) {
          _tab = 'lojas';
        }
        if (!wantsPlaces && products.isEmpty) {
          _error = 'Nenhum produto encontrado nos catálogos oficiais disponíveis nem nos preços cadastrados dos mercados próximos. Tente outro nome ou marca.';
        }
        if (wantsPlaces && places?.places.isEmpty == true) {
          _error = 'Nenhuma loja encontrada nesta região. Tente ampliar o raio.';
        }
        if (!wantsPlaces && places == null && origin == null) {
          _error = 'Produtos pesquisados. Ative a localização para também encontrar mercados próximos.';
        }
      });
      if (places?.places.isNotEmpty == true) {
        _map.fitCamera(CameraFit.coordinates(
          coordinates: [origin!, ...places!.places.take(15).map((p) => p.point)],
          padding: const EdgeInsets.all(44),
          maxZoom: 16,
        ));
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isPlaceQuery(String query) {
    final q = query.toLowerCase().replaceAll('ã', 'a').replaceAll('á', 'a').replaceAll('é', 'e').replaceAll('ó', 'o').replaceAll('ú', 'u');
    const terms = [
      'perto de mim', 'proximo de mim', 'proximo', 'perto', 'onde fica',
      'loja', 'supermercado', 'mercado perto', 'posto', 'farmacia', 'farmácia',
      'padaria', 'acougue', 'açougue', 'hortifruti', 'restaurante', 'próximo',
    ];
    return terms.any(q.contains);
  }

  void _select(AiPlace p) {
    setState(() => _selected = p);
    _map.move(p.point, 16);
  }

  Future<void> _addToList(AiProduct p) async {
    final product = Product(
      id: p.catalogProductId ?? externalCartProductId('${p.source}|${p.id}'),
      name: p.title,
      imageUrl: p.image,
      minPrice: p.price?.toStringAsFixed(2),
      sourceLabel: p.source,
    );
    await ref.read(cartControllerProvider.notifier).add(
      product,
      1,
      localOnly: p.catalogProductId == null,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${p.title} adicionado à sua lista.')),
    );
  }

  Future<void> _directions(AiPlace p) => launchUrl(
    Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${p.point.latitude},${p.point.longitude}'),
    mode: LaunchMode.externalApplication,
  );

  @override
  Widget build(BuildContext context) {
    final places = _result?.places ?? const <AiPlace>[];
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Pesquisar produtos'),
        actions: [
          IconButton(
            tooltip: 'Usar minha localização',
            onPressed: _useGps,
            icon: const Icon(Icons.my_location_rounded),
          ),
          IconButton(tooltip: 'Minha lista', onPressed: () => context.push(AppRoutes.cart), icon: Badge(isLabelVisible: (ref.watch(cartCountProvider)) > 0, label: Text('${ref.watch(cartCountProvider)}'), child: const Icon(Icons.playlist_add_check_rounded))),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.tealSoft,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Row(children: [
                Icon(Icons.bolt_rounded, size: 15, color: AppColors.tealDark),
                SizedBox(width: 4),
                Text('AO VIVO', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.tealDark)),
              ]),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: _GlassPanel(
                  radius: 28,
                  padding: const EdgeInsets.all(20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppColors.tealStrong, AppColors.teal]),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.shopping_bag_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(height: 14),
                    Text('Compare antes de comprar', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(height: 5),
                    Text('Pesquise em catálogos oficiais e encontre mercados físicos próximos com a localização do aparelho. Ao adicionar, o produto fica salvo na sua lista do HelpLocal.',
                      style: const TextStyle(color: AppColors.inkSoft, height: 1.4)),
                    const SizedBox(height: 18),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .88),
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(color: AppColors.tealSoft),
                        boxShadow: [BoxShadow(color: AppColors.tealStrong.withValues(alpha: .07), blurRadius: 18, offset: const Offset(0, 7))],
                      ),
                      child: TextField(
                        controller: _input,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _search,
                        decoration: InputDecoration(
                          hintText: 'O que você está procurando?',
                          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.tealDark),
                          suffixIcon: IconButton(
                            onPressed: _loading ? null : _search,
                            icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                            style: IconButton.styleFrom(backgroundColor: AppColors.orangeStrong, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 17),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 36,
                      child: ListView(scrollDirection: Axis.horizontal, children: [
                        for (final s in _suggestions)
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: ActionChip(
                              label: Text(s),
                              onPressed: _loading ? null : () => _search(s),
                              backgroundColor: Colors.white.withValues(alpha: .72),
                              side: const BorderSide(color: AppColors.outline),
                              shape: const StadiumBorder(),
                            ),
                          ),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    Text(_aiStatus, style: const TextStyle(fontSize: 11, color: AppColors.grey)),
                  ]),
                ),
              ),
            ),
            if (_loading)
              const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.symmetric(horizontal: 18), child: LinearProgressIndicator(minHeight: 3))),
            if (_error != null)
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: _GlassPanel(child: Row(children: [const Icon(Icons.wifi_off_rounded, color: AppColors.error), const SizedBox(width: 10), Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.error)))])),
              )),
            if (_result != null || _products.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(children: [
                    Expanded(child: _SectionTab(label: 'Produtos', count: _products.length, selected: _tab == 'produtos', onTap: () => setState(() => _tab = 'produtos'))),
                    const SizedBox(width: 9),
                    Expanded(child: _SectionTab(label: 'Lojas próximas', count: places.length, selected: _tab == 'lojas', onTap: () => setState(() => _tab = 'lojas'))),
                  ]),
                ),
              ),
            if (_tab == 'produtos' && _products.isNotEmpty) ...[
              const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(18, 0, 18, 9), child: Row(children: [Icon(Icons.south_rounded, size: 16, color: AppColors.tealDark), SizedBox(width: 6), Text('Menor preço primeiro', style: TextStyle(fontSize: 12, color: AppColors.tealDark, fontWeight: FontWeight.w700))]))),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
                sliver: SliverList.separated(
                  itemCount: _products.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _ProductCard(product: _products[i], onAdd: () => _addToList(_products[i])),
                ),
              ),
            ] else if (_tab == 'lojas' && places.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: SizedBox(
                      height: 230,
                      child: Stack(children: [
                        FlutterMap(
                          mapController: _map,
                          options: MapOptions(initialCenter: _center, initialZoom: 13, minZoom: MapLimits.minZoom, maxZoom: MapLimits.maxZoom, cameraConstraint: MapLimits.cameraConstraint),
                          children: [
                            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'br.com.helplocal.app'),
                            MarkerLayer(markers: [
                              Marker(point: _center, width: 18, height: 18, child: const DecoratedBox(decoration: BoxDecoration(color: AppColors.tealStrong, shape: BoxShape.circle, border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 3))))),
                              for (final p in places) Marker(point: p.point, width: 38, height: 38, child: GestureDetector(onTap: () => _select(p), child: Icon(Icons.location_on_rounded, size: p.id == _selected?.id ? 42 : 34, color: p.id == _selected?.id ? AppColors.orangeStrong : AppColors.tealStrong))),
                            ]),
                            const RichAttributionWidget(attributions: [TextSourceAttribution('© OpenStreetMap contributors')]),
                          ],
                        ),
                        Positioned(right: 10, top: 10, child: FloatingActionButton.small(heroTag: 'ai-gps', onPressed: _useGps, backgroundColor: Colors.white, foregroundColor: AppColors.tealDark, child: const Icon(Icons.my_location_rounded))),
                      ]),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.separated(
                  itemCount: places.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 9),
                  itemBuilder: (context, i) => _PlaceCard(place: places[i], selected: places[i].id == _selected?.id, onTap: () { _select(places[i]); }, onDirections: () => _directions(places[i])),
                ),
              ),
            ] else if (_result != null)
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(_tab == 'produtos' ? 'Nenhum produto correspondente encontrado nas fontes consultadas. Confira a grafia ou tente marca e tamanho.' : 'Nenhuma loja próxima encontrada.', style: const TextStyle(color: AppColors.grey)))))
            else
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
            if (_result != null || _products.isNotEmpty)
              const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 22), child: Text('Os resultados vêm dos catálogos online que responderam à consulta. Os produtos são salvos na sua lista do HelpLocal; nenhum site de mercado será aberto ao adicioná-los.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppColors.grey, height: 1.4)))),
          ],
        ),
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({required this.child, this.padding = const EdgeInsets.all(15), this.radius = 22});
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .72),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Colors.white.withValues(alpha: .92), width: 1.2),
          boxShadow: [BoxShadow(color: AppColors.tealStrong.withValues(alpha: .07), blurRadius: 26, offset: const Offset(0, 10))],
        ),
        child: child,
      ),
    ),
  );
}

class _SectionTab extends StatelessWidget {
  const _SectionTab({required this.label, required this.count, required this.selected, required this.onTap});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      decoration: BoxDecoration(
        color: selected ? AppColors.tealStrong : Colors.white.withValues(alpha: .7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: selected ? AppColors.tealStrong : AppColors.outline),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: selected ? Colors.white : AppColors.ink, fontWeight: FontWeight.w700, fontSize: 12))),
        const SizedBox(width: 6),
        Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: selected ? Colors.white.withValues(alpha: .2) : AppColors.tealSoft, borderRadius: BorderRadius.circular(20)), child: Text('$count', style: TextStyle(color: selected ? Colors.white : AppColors.tealDark, fontWeight: FontWeight.w800, fontSize: 10))),
      ]),
    ),
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onAdd});
  final AiProduct product;
  final VoidCallback onAdd;
  String get _price => product.price == null ? 'Preço não disponível' : 'R\$ ${product.price!.toStringAsFixed(2).replaceAll('.', ',')}';
  @override
  Widget build(BuildContext context) => _GlassPanel(
    padding: const EdgeInsets.all(12),
    child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 94, height: 100, color: Colors.white,
            child: product.image == null ? const Icon(Icons.shopping_bag_outlined, color: AppColors.grey, size: 34) : Image.network(product.image!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.shopping_bag_outlined, color: AppColors.grey, size: 34)),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(product.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.25)),
          const SizedBox(height: 7),
          Text(_price, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 19, color: AppColors.tealDark)),
          const SizedBox(height: 4),
          Text('${product.source} • ${product.seller ?? 'Vendedor online'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.grey)),
          if (product.verifiedAt != null) Text('Consulta: ${_time(product.verifiedAt!)}', style: const TextStyle(fontSize: 10, color: AppColors.grey)),
        ])),
        const SizedBox(width: 7),
        Column(children: [
          IconButton(onPressed: onAdd, tooltip: 'Adicionar à lista', icon: const Icon(Icons.add_shopping_cart_rounded, color: AppColors.orangeStrong)),
        ]),
      ]),
  );
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.place, required this.selected, required this.onTap, required this.onDirections});
  final AiPlace place;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDirections;
  @override
  Widget build(BuildContext context) => _GlassPanel(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 42, height: 42, decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.storefront_rounded, color: AppColors.tealDark)),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(place.name, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)), Text('${place.distanceKm.toStringAsFixed(1)} km de distância', style: const TextStyle(color: AppColors.grey, fontSize: 12))])),
          IconButton(onPressed: onDirections, icon: const Icon(Icons.directions_rounded, color: AppColors.orangeStrong)),
        ]),
        if (place.address != null && place.address!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 7), child: Text(place.address!, style: const TextStyle(fontSize: 12, color: AppColors.inkSoft))),
        const SizedBox(height: 8),
        if (place.prices.isNotEmpty) ...[
          for (final price in place.prices.take(3)) Padding(padding: const EdgeInsets.only(top: 5), child: Row(children: [Expanded(child: Text('${price['product']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))), Text('R\$ ${(price['price'] as num).toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(color: AppColors.tealDark, fontWeight: FontWeight.w800))])),
          const SizedBox(height: 5),
          const Text('Preço identificado na página pública da loja', style: TextStyle(fontSize: 10, color: AppColors.grey)),
        ] else
          Text(place.priceStatus == 'no_public_prices' ? 'Site oficial consultado; nenhum preço público estruturado foi encontrado.' : place.priceStatus == 'no_official_website' ? 'A loja não possui site oficial cadastrado nesta fonte.' : 'Preço não confirmado nesta consulta.', style: const TextStyle(fontSize: 11, color: AppColors.grey)),
      ]),
    ),
  );
}

String _time(String raw) {
  final date = DateTime.tryParse(raw)?.toLocal();
  if (date == null) return raw;
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
