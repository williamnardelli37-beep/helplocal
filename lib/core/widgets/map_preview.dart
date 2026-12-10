import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/app_colors.dart';
import '../../features/map/application/map_limits.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'market_logo.dart';

/// Ponto de mercado a mostrar no mapa.
class MapMarket {
  const MapMarket({
    required this.name,
    required this.point,
    this.best = false,
    this.logoUrl,
  });

  final String name;
  final LatLng point;
  final String? logoUrl;

  /// Destaca o estabelecimento mais barato.
  final bool best;
}

/// Mapa com mercados + localização do utilizador (ecrã "Locais" do PDF).
///
/// Tiles OpenStreetMap via flutter_map 8. Os pins usam o logótipo (ou a
/// inicial) do estabelecimento; o utilizador aparece como ponto teal
/// pulsante.
class MarketMap extends StatelessWidget {
  const MarketMap({
    super.key,
    required this.center,
    this.markets = const [],
    this.userLocation,
    this.zoom = 13,
    this.interactive = true,
    this.height = 320,
  });

  final LatLng center;
  final List<MapMarket> markets;
  final LatLng? userLocation;
  final double zoom;
  final bool interactive;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: center,
          initialZoom: zoom,
          minZoom: MapLimits.minZoom,
          maxZoom: MapLimits.maxZoom,
          cameraConstraint: MapLimits.cameraConstraint,
          interactionOptions: InteractionOptions(
            flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
          ),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'br.com.helplocal.helplocal_app',
          ),
          if (userLocation != null)
            MarkerLayer(markers: [
              Marker(
                point: userLocation!,
                width: 48,
                height: 48,
                child: const PulsingLocationDot(),
              ),
            ]),
          MarkerLayer(
            markers: [
              for (final m in markets)
                Marker(
                  key: ValueKey('${m.name}@${m.point}'),
                  point: m.point,
                  width: MarketPin.markerSize.width,
                  height: MarketPin.markerSize.height,
                  alignment: Alignment.topCenter,
                  child: Semantics(
                    label: m.name,
                    excludeSemantics: true,
                    child: MarketPin(
                        label: m.name, best: m.best, logoUrl: m.logoUrl),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pin de mercado — círculo com o logótipo (ou a inicial) sobre uma
/// haste curta. Com logótipo, a cor do pin passa para o anel à volta.
class MarketPin extends StatelessWidget {
  const MarketPin({
    super.key,
    required this.label,
    this.best = false,
    this.logoUrl,
  });

  final String label;
  final bool best;

  /// `null` mostra a inicial (também enquanto o logótipo carrega).
  final String? logoUrl;

  /// Maior com logótipo, para a marca ser legível.
  static const _size = 44.0;
  static const _logoSize = 52.0;
  static const _ring = 2.5;

  /// Caixa do `Marker` onde cabe qualquer das variantes (com a haste).
  static const markerSize = Size(56, 62);

  @override
  Widget build(BuildContext context) {
    final color = best ? AppColors.priceBest : AppColors.ink;
    final initial = Text(
      label.isEmpty ? '?' : label[0].toUpperCase(),
      style: AppTypography.bodyStrong
          .copyWith(color: Colors.white, fontSize: 18),
    );
    final head = logoUrl == null
        ? Container(
            width: _size,
            height: _size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: _ring),
              boxShadow: AppShadows.floating,
            ),
            child: initial,
          )
        : Container(
            width: _logoSize,
            height: _logoSize,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(_ring),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: AppShadows.floating,
            ),
            child: MarketLogo(
              url: logoUrl,
              size: _logoSize - 2 * _ring,
              fallback: initial,
            ),
          );
    // Encostado ao fundo da caixa: a ponta da haste fica no ponto do mapa.
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        head,
        Container(
          width: 3,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

/// Ponto pulsante da localização actual do utilizador.
class PulsingLocationDot extends StatefulWidget {
  const PulsingLocationDot({super.key});

  @override
  State<PulsingLocationDot> createState() => _PulsingLocationDotState();
}

class _PulsingLocationDotState extends State<PulsingLocationDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            // Onda expansiva.
            Container(
              width: 16 + 32 * t,
              height: 16 + 32 * t,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.teal.withValues(alpha: 0.35 * (1 - t)),
              ),
            ),
            // Ponto central.
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.teal,
                border: Border.all(color: Colors.white, width: 3),
              ),
            ),
          ],
        );
      },
    );
  }
}
