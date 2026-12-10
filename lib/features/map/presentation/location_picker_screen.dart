import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/map_attribution.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/gps_service.dart';
import '../application/map_limits.dart';
import '../application/nearby_origin.dart';

/// Escolher um ponto no mapa: o pino fica fixo no centro e o utilizador
/// arrasta o mapa por baixo dele. Devolve o [LatLng] escolhido no `pop`
/// (ou `null` se voltar atrás).
class LocationPickerScreen extends ConsumerStatefulWidget {
  const LocationPickerScreen({super.key, this.initial});

  /// Ponto de partida (a localização guardada); sem ele, a origem actual
  /// da app e, em último caso, o centro por omissão dos mapas.
  final LatLng? initial;

  /// Tempo máximo à espera de uma leitura do GPS.
  static const gpsTimeout = Duration(seconds: 10);

  @override
  ConsumerState<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  final _map = MapController();
  bool _locating = false;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _goToCurrent() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _locating = true);
    final gps = ref.read(gpsServiceProvider);
    try {
      final access = await gps.access();
      if (!mounted) return;
      if (!access.isGranted) {
        // Cada motivo tem o seu passo: voltar a tentar, ou ir às
        // definições (da app ou do aparelho).
        _notify(
          switch (access) {
            GpsAccess.deniedForever => l10n.gpsDeniedForever,
            GpsAccess.serviceOff => l10n.gpsOff,
            _ => l10n.gpsDenied,
          },
          action: access == GpsAccess.denied
              ? null
              : SnackBarAction(
                  label: l10n.openSettings,
                  onPressed: () => gps.openSettings(access),
                ),
        );
        return;
      }
      final here =
          await gps.current().timeout(LocationPickerScreen.gpsTimeout);
      if (!mounted) return;
      _map.move(here, 17);
    } catch (_) {
      if (!mounted) return;
      _notify(l10n.locationUnavailable);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _notify(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final known = widget.initial ?? ref.read(exactOriginProvider);
    final start = known ?? MapLimits.fallbackCenter;

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(l10n.pickOnMapTitle),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: start,
              initialZoom: known == null ? 13 : 17,
              minZoom: MapLimits.minZoom,
              maxZoom: MapLimits.maxZoom,
              cameraConstraint: MapLimits.cameraConstraint,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'br.com.helplocal.helplocal_app',
              ),
              const MapAttribution(source: 'OpenStreetMap contributors'),
            ],
          ),
          // Pino fixo: a ponta assenta no centro do mapa.
          IgnorePointer(
            child: Center(
              child: FractionalTranslation(
                translation: const Offset(0, -0.5),
                child: Icon(Icons.location_on_rounded,
                    key: const Key('picker-pin'),
                    size: 48,
                    // Laranja é da promoção: o pino usa o teal de marca.
                    color: AppColors.tealDark,
                    shadows: [
                      for (final s in AppShadows.floating)
                        Shadow(
                            color: s.color,
                            blurRadius: s.blurRadius,
                            offset: s.offset),
                    ]),
              ),
            ),
          ),
          Positioned(
            top: AppSpacing.md,
            left: AppSpacing.screen,
            right: AppSpacing.screen,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                boxShadow: AppShadows.floating,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(l10n.pickOnMapHint,
                    style:
                        AppTypography.caption.copyWith(color: AppColors.ink)),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.screen,
            right: AppSpacing.screen,
            bottom: AppSpacing.xl,
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FloatingActionButton.small(
                    heroTag: 'picker-gps',
                    tooltip: l10n.useCurrentLocation,
                    onPressed: _locating ? null : _goToCurrent,
                    child: _locating
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.my_location_rounded),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: l10n.confirmLocation,
                    onPressed: () {
                      // Aberto por link directo não há para onde voltar.
                      if (context.canPop()) context.pop(_map.camera.center);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
