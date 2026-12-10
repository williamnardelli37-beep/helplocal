import '../../../core/layout/master_detail.dart';
import '../../../core/layout/posture.dart';
import '../../../core/layout/sheet_anchor.dart';
import '../../../core/layout/two_pane.dart';
import '../../../core/layout/window_class.dart';
import '../../../core/router/navigation_ext.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/async_error_view.dart';
import '../../../core/widgets/map_attribution.dart';
import '../../../core/widgets/map_preview.dart';
import '../../../core/widgets/market_logo.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../markets/application/markets_providers.dart';
import '../../markets/domain/market.dart';
import '../application/location_controller.dart';
import '../application/map_limits.dart';
import '../application/route_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'widgets/map_search_sheet.dart';
import 'widgets/map_tools_fab.dart';

/// Locais (Fase 5): mapa OSM com mercados e postos, GPS em tempo real
/// (marcador desliza entre leituras; câmara segue o utilizador até ele
/// arrastar o mapa), rota por estrada (OSRM) até ao estabelecimento
/// seleccionado e menu de ferramentas (zoom, recentrar, pesquisa,
/// satélite) escondido atrás de um botão.
///
/// Layout adaptativo (M3): num telefone o mapa ocupa o ecrã e o
/// seleccionado aparece num cartão; em ecrãs largos a lista fica à
/// esquerda e o mapa à direita (a selecção sincroniza nos dois sentidos e
/// o perfil abre no lugar da lista); no Flip meio aberto o mapa fica em
/// cima e a lista em baixo (A6).
class PlacesScreen extends ConsumerStatefulWidget {
  const PlacesScreen({
    super.key,
    this.detail,
    this.detailOpen = false,
    this.detailMarketId,
  });

  /// Navigator do perfil aberto a partir de Locais
  /// (`/locais/mercado/:id`), entregue pelo `ShellRoute`.
  final Widget? detail;
  final bool detailOpen;

  /// Mercado do perfil aberto (`/locais/mercado/:id`): fica seleccionado
  /// e centrado no mapa, também quando se chega por link.
  final int? detailMarketId;

  @override
  ConsumerState<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends ConsumerState<PlacesScreen>
    with TickerProviderStateMixin {
  final _mapController = MapController();
  final _tools = MapToolsFabController();
  bool _satellite = false;

  /// Imagens de satélite grátis e sem chave (Esri World Imagery).
  static const _satelliteTiles =
      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/'
      'MapServer/tile/{z}/{y}/{x}';
  static const _osmTiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  bool _showMarkets = true;
  bool _showStations = true;
  Market? _selected;
  RouteResult? _route;
  bool _loadingRoute = false;

  /// Origem usada na última rota — para a refazer quando o utilizador se
  /// afasta dela em modo GPS.
  LatLng? _routeOrigin;

  /// A câmara acompanha o GPS até o utilizador mexer no mapa.
  bool _follow = false;

  /// Logótipos nos pins só com o mapa próximo: mais afastado os pins
  /// sobrepõem-se e a inicial lê-se melhor (e não se pedem dezenas de
  /// imagens de uma vez).
  final _logosOnMap = ValueNotifier(true);
  static const _logoMinZoom = 12.0;

  /// No máximo isto de logótipos no mapa de cada vez — os dos mercados
  /// mais próximos (a lista já vem por distância). `/markets/nearby`
  /// devolve até 300, e cada logótipo é um pedido de imagem.
  static const maxLogosOnMap = 40;

  /// O mapa muda de sítio quando o layout muda (dobrar/desdobrar, rodar):
  /// a chave global mantém-lhe o estado (câmara, tiles).
  final _mapKey = GlobalKey(debugLabel: 'places-map');
  final _detailKey = GlobalKey(debugLabel: 'places-detail');
  final _listScroll = ScrollController();
  final _listKeys = <int, GlobalKey>{};

  /// A lista nunca fica mais estreita do que isto (Fold5 aberto: metade
  /// esquerda da dobra).
  static const _minListPane = 240.0;

  /// Distância mínima ao ponto de partida da rota para a recalcular.
  static const _rerouteMeters = 100.0;
  static const _distance = Distance();

  /// Posição desenhada do utilizador em modo GPS — interpolada entre a
  /// leitura anterior e a nova para o marcador deslizar em vez de saltar.
  /// `null` fora do modo GPS (usa-se o ponto do provider directamente).
  LatLng? _displayOrigin;
  late final AnimationController _markerAnim;
  Animation<double> _latAnim = const AlwaysStoppedAnimation(0);
  Animation<double> _lngAnim = const AlwaysStoppedAnimation(0);

  /// Voo da câmara para zoom, recentrar e pesquisa.
  late final AnimationController _cameraAnim;
  Animation<double> _camLat = const AlwaysStoppedAnimation(0);
  Animation<double> _camLng = const AlwaysStoppedAnimation(0);
  Animation<double> _camZoom = const AlwaysStoppedAnimation(0);

  @override
  void initState() {
    super.initState();
    // Criados aqui (não lazy): um `late final` só tocado no dispose
    // criaria o ticker com o widget já desmontado.
    _markerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..addListener(_onMarkerFrame);
    _cameraAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    )..addListener(_onCameraFrame);
  }

  @override
  void dispose() {
    _cameraAnim.dispose();
    _markerAnim.dispose();
    _mapController.dispose();
    _listScroll.dispose();
    _logosOnMap.dispose();
    super.dispose();
  }

  void _onCameraFrame() {
    _mapController.move(
        LatLng(_camLat.value, _camLng.value), _camZoom.value);
  }

  void _flyTo(LatLng target, {double? zoom}) {
    _cameraAnim.stop();
    final camera = _mapController.camera;
    final curve =
        CurvedAnimation(parent: _cameraAnim, curve: Curves.easeOutCubic);
    _camLat = Tween(begin: camera.center.latitude, end: target.latitude)
        .animate(curve);
    _camLng = Tween(begin: camera.center.longitude, end: target.longitude)
        .animate(curve);
    _camZoom =
        Tween(begin: camera.zoom, end: zoom ?? camera.zoom).animate(curve);
    _cameraAnim.forward(from: 0);
  }

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    _flyTo(camera.center, zoom: MapLimits.clampZoom(camera.zoom + delta));
  }

  void _recenter(LatLng? origin, {required bool live}) {
    if (origin == null) return;
    // Em modo GPS, recentrar volta a ligar o seguimento.
    _follow = live;
    _flyTo(origin, zoom: 15);
  }

  Future<void> _search(List<Market> places) async {
    final picked = await showMapSearchSheet(context,
        places: places, anchorPoint: anchorOf(_mapKey.currentContext));
    if (picked == null || !mounted) return;
    _follow = false;
    _select(picked);
    _flyTo(picked.location, zoom: 16);
  }

  void _onMarkerFrame() {
    final point = LatLng(_latAnim.value, _lngAnim.value);
    setState(() => _displayOrigin = point);
    // Seguir em cada frame faz a câmara deslizar junto com o marcador.
    if (_follow) _mapController.move(point, _mapController.camera.zoom);
  }

  /// Desliza o marcador de onde está até [target].
  void _glideTo(LatLng target) {
    final from = _displayOrigin;
    if (from == null) {
      // Sem posição desenhada anterior (primeira leitura GPS): salta.
      _markerAnim.stop();
      setState(() => _displayOrigin = target);
      return;
    }
    _markerAnim.stop();
    final curve =
        CurvedAnimation(parent: _markerAnim, curve: Curves.easeInOutCubic);
    _latAnim = Tween(begin: from.latitude, end: target.latitude).animate(curve);
    _lngAnim =
        Tween(begin: from.longitude, end: target.longitude).animate(curve);
    _markerAnim.forward(from: 0);
  }

  void _select(Market market) {
    setState(() {
      _selected = market;
      _route = null;
      _routeOrigin = null;
    });
    // Ecrã largo: a lista acompanha o pin tocado.
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealInList(market));
    // Com um perfil aberto, escolher outro mercado troca o perfil: o
    // painel não pode ficar a mostrar o mercado anterior.
    if (widget.detailOpen && widget.detailMarketId != market.id) {
      _syncedDetailId = market.id;
      context.openPlacesMarket(market.id);
    }
  }

  /// Estabelecimentos da lista no último build (a ordem dos itens).
  List<Market> _listed = const [];

  /// Leva o item de [market] para a zona visível da lista, a ~1/3 do
  /// topo. A lista é preguiçosa: se o item ainda não foi construído (está
  /// longe), salta primeiro para uma posição estimada pela altura média
  /// real dos itens e afina quando ele aparece.
  Future<void> _revealInList(Market market) async {
    if (!mounted || !_listScroll.hasClients) return;
    final item = _listKeys[market.id]?.currentContext;
    if (item != null && item.mounted) {
      await Scrollable.ensureVisible(item,
          duration: AppMotion.base, curve: AppMotion.curve, alignment: 0.3);
      return;
    }
    final index = _listed.indexWhere((m) => m.id == market.id);
    if (index < 0) return;
    final position = _listScroll.position;
    final average = (position.maxScrollExtent + position.viewportDimension) /
        _listed.length;
    final target = (index * average - position.viewportDimension * 0.3)
        .clamp(0.0, position.maxScrollExtent);
    await _listScroll.animateTo(target,
        duration: AppMotion.base, curve: AppMotion.curve);
    if (!mounted) return;
    // Já construído: alinha com precisão.
    await WidgetsBinding.instance.endOfFrame;
    final built = _listKeys[market.id]?.currentContext;
    if (built != null && built.mounted) {
      await Scrollable.ensureVisible(built,
          duration: AppMotion.fast, curve: AppMotion.curve, alignment: 0.3);
    }
  }

  /// Último perfil já reflectido no mapa.
  int? _syncedDetailId;

  /// Selecciona e centra o mercado do perfil aberto, quando os pins já
  /// chegaram (no 1.º frame por link ainda podem estar a carregar).
  void _syncDetail(List<Market> places) {
    final id = widget.detailMarketId;
    if (id == null || id == _syncedDetailId) return;
    final market = places.where((m) => m.id == id).firstOrNull;
    if (market == null) return;
    _syncedDetailId = id;
    // "Ver perfil" do mercado já seleccionado: não há nada a sincronizar.
    // Voltar a seleccioná-lo apagava a rota desenhada, desligava o
    // seguimento do GPS e forçava o zoom.
    if (_selected?.id == id) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _follow = false;
      _select(market);
      _flyTo(market.location, zoom: 16);
    });
  }

  void _clearSelection() {
    _tools.close();
    setState(() {
      _selected = null;
      _route = null;
      _routeOrigin = null;
    });
  }

  Future<void> _loadRoute(LatLng origin) async {
    final l10n = AppLocalizations.of(context);
    final target = _selected;
    if (target == null) return;
    setState(() => _loadingRoute = true);
    try {
      final route = await ref
          .read(routeServiceProvider)
          .route(origin, target.location);
      if (!mounted || _selected?.id != target.id) return;
      setState(() {
        _route = route;
        _routeOrigin = origin;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.routeError)));
    } finally {
      if (mounted) setState(() => _loadingRoute = false);
    }
  }

  Future<void> _toggleGps() async {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(mapLocationProvider.notifier);
    if (ref.read(mapLocationProvider).value?.live ?? false) {
      _follow = false;
      await controller.stopTracking();
      return;
    }
    final ok = await controller.startTracking();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.locationDenied)));
      return;
    }
    final origin = ref.read(mapLocationProvider).value?.point;
    if (origin != null) {
      _follow = true;
      _mapController.move(origin, 15);
    }
  }

  /// Nova posição GPS: segue com a câmara e refaz a rota se o utilizador
  /// já se afastou o suficiente do ponto onde ela foi calculada.
  void _onLiveOrigin(MapOrigin? previous, MapOrigin? next) {
    if (next == null || !next.live) {
      // Fora do modo GPS o marcador volta ao ponto do provider sem animar.
      _markerAnim.stop();
      if (_displayOrigin != null) setState(() => _displayOrigin = null);
      return;
    }
    if (previous?.point == next.point) return;
    _glideTo(next.point);
    final routeOrigin = _routeOrigin;
    if (_route != null &&
        !_loadingRoute &&
        routeOrigin != null &&
        _distance(routeOrigin, next.point) >= _rerouteMeters) {
      _loadRoute(next.point);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Pins: `/markets/nearby` (raio 15 km) com a origem "grossa" — a
    // distância local ao mover o GPS é recalculada pelos widgets.
    final places = ref.watch(nearbyMarketsProvider(null));
    final originState = ref.watch(mapLocationProvider).value;
    final origin = originState?.point;
    final live = originState?.live ?? false;
    ref.listen(mapLocationProvider,
        (prev, next) => _onLiveOrigin(prev?.value, next.value));

    // Flip meio aberto: mapa em cima, lista em baixo (A6). Ecrã largo
    // (não compact): lista à esquerda, mapa à direita.
    final flex = postureOf(context).kind == PostureKind.halfOpenedHorizontal;
    final wide =
        flex || widthClassFor(paneWidthOf(context)) != WidthClass.compact;
    // O Navigator do perfil fica sempre montado (ver `MasterDetail`): o
    // botão Voltar do sistema precisa dele, e o perfil entra animado.
    final open = widget.detailOpen;
    final detail = Positioned.fill(
      // Chave: o Navigator muda de sítio entre layouts (por cima do mapa
      // ou dentro do painel da lista) sem ser recriado.
      key: _detailKey,
      child: DetailSlot(
        open: open,
        child: widget.detail ?? const SizedBox.shrink(),
      ),
    );
    // Em ecrã largo o detalhe vive dentro do painel da lista — que só
    // existe com os mercados carregados. A carregar ou em erro fica por
    // cima do ecrã, como no telefone: o Navigator tem de existir sempre,
    // ou o botão Voltar rebenta (Fold aberto, tablets, paisagem).
    final detailInList = wide && places.hasValue;

    final scaffold = Scaffold(
      appBar: AppBar(title: Text(l10n.navPlaces)),
      // Um refresh falhado (ou o retry automático) não tira os pins do mapa.
      body: places.when(
        skipError: true,
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AsyncErrorView(
          error: e,
          onRetry: () => ref.invalidate(nearbyMarketsProvider(null)),
        ),
        data: (data) {
          final visible = [
            for (final m in data)
              if (m.isFuelStation ? _showStations : _showMarkets) m,
          ];
          _syncDetail(data);
          final map = _buildMap(context, data, visible,
              origin: origin, live: live, withCard: !wide);
          if (!wide) return map;
          // Ecrã largo: o perfil abre por cima da lista, no painel dela.
          final side = Stack(
            children: [_buildList(context, visible, origin), detail],
          );
          return flex
              ? TwoPane.vertical(top: map, bottom: side)
              : TwoPane(
                  minPaneWidth: _minListPane,
                  start: side,
                  end: map,
                  single: map,
                );
        },
      ),
    );

    // Telefone: o perfil abre por cima do mapa, que continua vivo por baixo.
    // Em ecrã largo o detalhe já está dentro do painel da lista.
    return Stack(children: [scaffold, if (!detailInList) detail]);
  }

  /// O mapa e os controlos por cima dele. Mesma chave em todos os
  /// layouts: dobrar ou rodar não perde a câmara.
  Widget _buildMap(
    BuildContext context,
    List<Market> all,
    List<Market> visible, {
    required LatLng? origin,
    required bool live,
    required bool withCard,
  }) {
    final l10n = AppLocalizations.of(context);
    final drawnOrigin = _displayOrigin ?? origin;
    final tilesEnabled = ref.watch(mapTilesEnabledProvider);
    final center = origin ?? MapLimits.fallbackCenter;
    // Os mercados que podem mostrar logótipo no mapa (tecto de pedidos).
    final withLogo = {
      for (final m in visible.where((m) => m.logoUrl != null))
        m.id,
    }.take(maxLogosOnMap).toSet();
    final selected = _selected;

    return KeyedSubtree(
      key: _mapKey,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 13,
              minZoom: MapLimits.minZoom,
              maxZoom: MapLimits.maxZoom,
              cameraConstraint: MapLimits.cameraConstraint,
              onTap: (_, _) => _clearSelection(),
              // Arrastar/zoom manual desliga o seguimento da câmara.
              onPositionChanged: (camera, hasGesture) {
                if (hasGesture) _follow = false;
                final logos = camera.zoom >= _logoMinZoom;
                if (logos != _logosOnMap.value) {
                  // Pode chegar a meio de um build do mapa.
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _logosOnMap.value = logos;
                  });
                }
              },
            ),
            children: [
              if (tilesEnabled)
                TileLayer(
                  // Key força a troca limpa da cache ao mudar de estilo.
                  key: ValueKey(_satellite),
                  urlTemplate: _satellite ? _satelliteTiles : _osmTiles,
                  userAgentPackageName: 'br.com.helplocal.helplocal_app',
                  maxNativeZoom: MapLimits.maxZoom.toInt(),
                ),
              if (_route != null)
                PolylineLayer(polylines: [
                  Polyline(
                    points: _route!.points,
                    strokeWidth: 5,
                    color: AppColors.teal,
                  ),
                ]),
              if (drawnOrigin != null)
                MarkerLayer(markers: [
                  Marker(
                    point: drawnOrigin,
                    width: 48,
                    height: 48,
                    child: const PulsingLocationDot(),
                  ),
                ]),
              ValueListenableBuilder(
                valueListenable: _logosOnMap,
                builder: (context, logos, _) => MarkerLayer(markers: [
                  for (final m in visible)
                    Marker(
                      // Chave pelo mercado: quando um pin entra ou sai do
                      // ecrã, os outros não trocam de imagem entre si.
                      key: ValueKey(m.id),
                      point: m.location,
                      width: MarketPin.markerSize.width,
                      height: MarketPin.markerSize.height,
                      alignment: Alignment.topCenter,
                      child: Semantics(
                        button: true,
                        selected: selected?.id == m.id,
                        label: m.tradeName,
                        onTap: () => _select(m),
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: () => _select(m),
                          child: MarketPin(
                            label: m.tradeName,
                            best: selected?.id == m.id,
                            logoUrl: logos && withLogo.contains(m.id)
                                ? m.logoUrl
                                : null,
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ],
          ),

          // Filtros mercados/postos.
          Positioned(
            top: AppSpacing.md,
            left: AppSpacing.screen,
            right: AppSpacing.screen,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                FilterChip(
                  label: Text(l10n.mapMarketsChip),
                  selected: _showMarkets,
                  onSelected: (v) => setState(() => _showMarkets = v),
                ),
                FilterChip(
                  label: Text(l10n.mapStationsChip),
                  selected: _showStations,
                  onSelected: (v) => setState(() => _showStations = v),
                ),
              ],
            ),
          ),

          // Em baixo, empilhados: ferramentas, GPS, cartão do seleccionado
          // (telefone) e a atribuição. Sem constantes de pixel: cada um
          // fica por cima do seguinte, seja qual for a altura do cartão.
          Positioned(
            left: AppSpacing.screen,
            right: AppSpacing.screen,
            bottom: AppSpacing.sm,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                MapToolsFab(
                  controller: _tools,
                  tooltip: l10n.mapTools,
                  actions: [
                    MapToolAction(
                      icon: Icons.add_rounded,
                      label: l10n.mapZoomIn,
                      closeOnTap: false,
                      onTap: () => _zoomBy(1),
                    ),
                    MapToolAction(
                      icon: Icons.remove_rounded,
                      label: l10n.mapZoomOut,
                      closeOnTap: false,
                      onTap: () => _zoomBy(-1),
                    ),
                    MapToolAction(
                      icon: Icons.center_focus_strong_rounded,
                      label: l10n.mapRecenter,
                      onTap: origin == null
                          ? null
                          : () => _recenter(origin, live: live),
                    ),
                    MapToolAction(
                      icon: Icons.search_rounded,
                      label: l10n.mapSearch,
                      onTap: () => _search(all),
                    ),
                    MapToolAction(
                      icon: _satellite
                          ? Icons.map_rounded
                          : Icons.satellite_alt_rounded,
                      label: _satellite ? l10n.mapNormal : l10n.mapSatellite,
                      selected: _satellite,
                      onTap: () => setState(() => _satellite = !_satellite),
                    ),
                    MapToolAction(
                      icon: Icons.traffic_rounded,
                      label: l10n.mapTraffic,
                      onTap: null,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                // GPS — sempre visível.
                FloatingActionButton.small(
                  heroTag: 'gps',
                  tooltip: live ? l10n.stopMyLocation : l10n.useMyLocation,
                  backgroundColor: live ? AppColors.teal : AppColors.surface,
                  foregroundColor:
                      live ? AppColors.surface : AppColors.tealDark,
                  onPressed: _toggleGps,
                  child: Icon(live
                      ? Icons.gps_fixed_rounded
                      : Icons.my_location_rounded),
                ),
                if (withCard && selected != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: _selectedCard(context, selected, origin),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                MapAttribution(
                  source: _satellite
                      ? 'Esri, Maxar, Earthstar Geographics'
                      : 'OpenStreetMap contributors',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _selectedCard(BuildContext context, Market market, LatLng? origin) =>
      _SelectedCard(
        market: market,
        origin: origin,
        route: _route,
        loadingRoute: _loadingRoute,
        onRoute: origin == null ? null : () => _loadRoute(origin),
        onProfile: () => context.openPlacesMarket(market.id),
      );

  /// Ecrã largo: a lista dos estabelecimentos visíveis. O seleccionado
  /// mostra as acções (rota, perfil) no lugar do item.
  Widget _buildList(
      BuildContext context, List<Market> visible, LatLng? origin) {
    final l10n = AppLocalizations.of(context);
    if (visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(l10n.mapNothingVisible,
              textAlign: TextAlign.center, style: AppTypography.body),
        ),
      );
    }
    _listed = visible;
    return ColoredBox(
      key: const Key('places-list'),
      color: AppColors.background,
      child: ListView.separated(
        controller: _listScroll,
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, i) {
          final m = visible[i];
          final key = _listKeys.putIfAbsent(m.id, GlobalKey.new);
          return KeyedSubtree(
            key: key,
            child: _selected?.id == m.id
                ? _selectedCard(context, m, origin)
                : _PlaceTile(
                    market: m,
                    origin: origin,
                    onTap: () {
                      _follow = false;
                      _select(m);
                      _flyTo(m.location, zoom: 16);
                    },
                  ),
          );
        },
      ),
    );
  }
}

/// Logótipo do estabelecimento; sem ele, o ícone de mercado ou posto.
class _PlaceAvatar extends StatelessWidget {
  const _PlaceAvatar(this.market);

  final Market market;

  @override
  Widget build(BuildContext context) {
    final fuel = market.isFuelStation;
    final tint = fuel ? AppTints.fuel : AppTints.grocery;
    return MarketLogo(
      url: market.logoUrl,
      size: 40,
      fallback: CircleAvatar(
        radius: 20,
        backgroundColor: tint.background,
        child: Icon(
          fuel ? Icons.local_gas_station_rounded : Icons.storefront_rounded,
          size: 20,
          color: tint.foreground,
        ),
      ),
    );
  }
}

/// Item da lista de Locais em ecrãs largos.
class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.market,
    required this.origin,
    required this.onTap,
  });

  final Market market;
  final LatLng? origin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final km = market.distanceFrom(origin)?.toStringAsFixed(1);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: _PlaceAvatar(market),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(market.tradeName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyStrong),
                    Text(
                      km == null ? market.address.display : '± $km km',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedCard extends StatelessWidget {
  const _SelectedCard({
    required this.market,
    required this.origin,
    required this.route,
    required this.loadingRoute,
    required this.onRoute,
    required this.onProfile,
  });

  final Market market;
  final LatLng? origin;
  final RouteResult? route;
  final bool loadingRoute;
  final VoidCallback? onRoute;
  final VoidCallback onProfile;

  /// Largura útil abaixo da qual "Rota" e "Ver perfil" perdem o ícone.
  static const _tightButtons = 300.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final straight = market.distanceFrom(origin)?.toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.floating,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _PlaceAvatar(market),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(market.tradeName,
                        style: AppTypography.bodyStrong,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      route != null
                          ? l10n.routeSummary(
                              route!.distanceKm.toStringAsFixed(1),
                              route!.durationMin)
                          : straight != null
                              ? '± $straight km'
                              : market.address.display,
                      style: AppTypography.caption.copyWith(
                        color: route != null
                            ? AppColors.priceBest
                            : AppColors.grey,
                        fontWeight: route != null
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Cartão estreito (lista ao lado do mapa num tablet pequeno): sem
          // ícones, para os dois rótulos caberem no mesmo tamanho.
          LayoutBuilder(builder: (context, box) {
            final tight = box.maxWidth < _tightButtons;
            return Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: l10n.routeButton,
                    icon: tight ? null : Icons.route_rounded,
                    dense: tight,
                    variant: AppButtonVariant.tonal,
                    loading: loadingRoute,
                    onPressed: onRoute,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppButton(
                    label: l10n.viewProfile,
                    icon: tight ? null : Icons.storefront_rounded,
                    dense: tight,
                    onPressed: onProfile,
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
