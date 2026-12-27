import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/layout/adaptive_grid.dart';
import '../../../core/layout/content_width.dart';
import '../../../core/layout/window_class.dart';
import '../../../core/router/navigation_ext.dart';
import '../../../core/theme/app_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/price_rank.dart';
import '../../../core/widgets/async_error_view.dart';
import '../../../core/widgets/result_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../map/application/nearby_origin.dart';
import '../../ai_search/ai_search_client.dart';
import '../application/fuel_providers.dart';

/// Combustível: tipos da API e postos ordenados por preço/L.
class FuelScreen extends ConsumerStatefulWidget {
  const FuelScreen({super.key});

  @override
  ConsumerState<FuelScreen> createState() => _FuelScreenState();
}

class _FuelScreenState extends ConsumerState<FuelScreen> {
  String _slug = 'gasolina_comum';
  bool _showNearby = false;
  String _nearbyFilter = 'posto';
  Future<List<AiSearchResult>>? _nearbyFuture;
  LatLng? _loadedOrigin;
  int _radiusKm = 5;
  // Uma consulta por categoria e raio: evita o limite do serviço de mapas.
  final _cache = <String, Future<List<AiSearchResult>>>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final types = ref.watch(fuelTypesProvider).value ?? const [];
    final offers = ref.watch(fuelOffersProvider(_slug));
    final origin = ref.watch(exactOriginProvider);
    final nearbyOrigin = ref.watch(nearbyOriginProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(l10n.shortcutFuel),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: contentPadding(context, maxWidth: AppLayout.maxGridWidth),
            child: Wrap(spacing: AppSpacing.sm, children: [
              ChoiceChip(
                label: const Text('Preços'),
                selected: !_showNearby,
                onSelected: (_) => setState(() => _showNearby = false),
              ),
              for (final option in const [
                ('posto', 'Postos'),
                ('eletrico', 'Elétricos'),
                ('conveniencia', 'Conveniências'),
              ])
                ChoiceChip(
                  label: Text(option.$2),
                  selected: _showNearby && _nearbyFilter == option.$1,
                  onSelected: (_) {
                    setState(() {
                      _showNearby = true;
                      _nearbyFilter = option.$1;
                      // Carregadores são mais raros: raio inicial maior.
                      _radiusKm = option.$1 == 'eletrico' ? 25 : 5;
                      _nearbyFuture = null;
                    });
                  },
                ),
            ]),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_showNearby || AppConfig.fromEnvironment.apiBaseUrl.isEmpty)
            Padding(
              padding: contentPadding(context, maxWidth: AppLayout.maxGridWidth),
              child: _showNearby
                  ? Wrap(spacing: AppSpacing.sm, children: [
                      for (final km in _nearbyFilter == 'eletrico'
                          ? const [10, 25, 50]
                          : const [5, 10, 20])
                        ChoiceChip(
                          label: Text('$km km'),
                          selected: _radiusKm == km,
                          onSelected: (_) => setState(() {
                            _radiusKm = km;
                            _nearbyFuture = null;
                          }),
                        ),
                    ])
                  : const Text('Preços de demonstração. Confirme no posto.'),
            ),
          const SizedBox(height: AppSpacing.sm),
          if (_showNearby)
            Expanded(child: _nearbyContent(origin, nearbyOrigin))
          else
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: contentPadding(context, maxWidth: AppLayout.maxGridWidth),
                    scrollDirection: Axis.horizontal,
                    itemCount: types.length,
                    separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                    itemBuilder: (_, i) {
                      final fuel = types[i];
                      return ChoiceChip(
                        label: Text(fuel.name),
                        selected: _slug == fuel.slug,
                        onSelected: (_) => setState(() => _slug = fuel.slug),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Expanded(child: offers.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => AsyncErrorView(
                    error: e,
                    onRetry: () => ref.invalidate(fuelOffersProvider(_slug)),
                  ),
                  data: (ranked) {
                    if (ranked.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Ainda não há preços cadastrados para este combustível na sua região. Tente outro tipo ou atualize sua localização.'),
                        ),
                      );
                    }
                    final padding = contentPadding(context, bottom: AppSpacing.xxl, maxWidth: AppLayout.maxGridWidth);
                    final pane = paneWidthOf(context);
                    final columns = gridColumnsFor(pane - padding.horizontal, widthClassFor(pane));
                    final prices = [for (final o in ranked) o.priceCents];
                    final ranks = rankPrices(prices);
                    final cheapest = prices.isEmpty ? 0 : prices.reduce((a, b) => a < b ? a : b);
                    Widget card(int i) {
                      final offer = ranked[i];
                      final km = offer.market.distanceFrom(origin);
                      final diff = offer.priceCents - cheapest;
                      final updated = offer.updatedAt;
                      final updatedLabel = updated == null
                          ? 'Atualização não informada'
                          : 'Preço ${updated.day.toString().padLeft(2, '0')}/${updated.month.toString().padLeft(2, '0')} às ${updated.hour.toString().padLeft(2, '0')}:${updated.minute.toString().padLeft(2, '0')}';
                      final distanceLabel = km == null
                          ? offer.market.address.display
                          : '± ${km.toStringAsFixed(1)} km';
                      return ResultCard(
                        name: offer.market.tradeName,
                        logoUrl: offer.market.logoUrl,
                        distance: '$distanceLabel · $updatedLabel',
                        price: formatMoney(offer.price),
                        priceUnit: '/L',
                        priceDelta: diff > 0 ? '+${formatCents(diff)}' : null,
                        rank: ranks[i],
                        bestLabel: l10n.bestLabel,
                        onTap: () => context.openMarket(offer.market.id),
                      );
                    }
                    return ListView.separated(
                      padding: padding,
                      itemCount: gridRowCount(ranked.length, columns),
                      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, row) => GridRow(
                        columns: columns,
                        children: [for (var i = row * columns; i < (row + 1) * columns && i < ranked.length; i++) card(i)],
                      ),
                    );
                  },
                )),
              ],
            )),
        ],
      )
    );
  }

  Future<List<AiSearchResult>> _loadNearby(LatLng origin) {
    if (_loadedOrigin != origin) _cache.clear();
    _loadedOrigin = origin;
    final query = switch (_nearbyFilter) {
      'eletrico' => 'carregador elétrico',
      'conveniencia' => 'loja de conveniência',
      _ => 'posto de combustível',
    };
    final radius = _radiusKm.toDouble();
    return _cache.putIfAbsent(
        '$_nearbyFilter-$_radiusKm',
        () async => [
              await ref.read(aiSearchClientProvider).search(query, origin,
                  radiusKm: radius, useAi: false),
            ]);
  }

  Widget _nearbyContent(LatLng? origin, LatLng? nearbyOrigin) {
    if (origin == null || nearbyOrigin == null) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('Cadastre seu endereço ou permita o acesso à localização para encontrar postos e carregadores próximos.'),
      ));
    }
    if (_loadedOrigin != nearbyOrigin) {
      _nearbyFuture = _loadNearby(nearbyOrigin);
    }
    final future = _nearbyFuture ??= _loadNearby(nearbyOrigin);
    return FutureBuilder<List<AiSearchResult>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return AsyncErrorView(error: snapshot.error!, onRetry: () => setState(() {
            _cache.remove('$_nearbyFilter-$_radiusKm');
            _nearbyFuture = _loadNearby(nearbyOrigin);
          }));
        }
        final allPlaces = [for (final result in snapshot.data ?? const <AiSearchResult>[]) ...result.places];
        final places = allPlaces.where((place) => place.kind == _nearbyFilter).toList()
          ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
        if (places.isEmpty) {
          final label = switch (_nearbyFilter) {
            'eletrico' => 'carregadores elétricos',
            'conveniencia' => 'lojas de conveniência',
            _ => 'postos de combustível',
          };
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Nenhum resultado de $label encontrado no raio pesquisado. Tente atualizar sua localização ou ampliar a busca.'),
          ));
        }
        return ListView.separated(
          padding: contentPadding(context, bottom: AppSpacing.xxl, maxWidth: AppLayout.maxGridWidth),
          itemCount: places.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final place = places[index];
            final electric = place.kind == 'eletrico';
            final convenience = place.kind == 'conveniencia';
            final icon = electric
                ? Icons.ev_station_rounded
                : convenience ? Icons.storefront_rounded : Icons.local_gas_station_rounded;
            final subtitle = [
              electric ? 'Recarga elétrica' : convenience ? 'Loja de conveniência' : 'Posto de combustível',
              '${place.distanceKm.toStringAsFixed(1)} km',
              if (place.brand != null) place.brand!,
              if (place.address != null) place.address!,
              if (electric) ...place.services.take(4),
              if (place.fuelTypes.isNotEmpty) place.fuelTypes.join(', '),
              for (final price in place.prices.take(2)) '${price['type']}: R\$ ${_formatFuelPrice(price['price'])}',
            ].join(' · ');
            return Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: CircleAvatar(child: Icon(icon)),
                title: Text(place.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(subtitle, maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showPlaceProfile(place),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showPlaceProfile(AiPlace place) async {
    final electric = place.kind == 'eletrico';
    final convenience = place.kind == 'conveniencia';
    final typeLabel = electric
        ? 'Estação de recarga elétrica'
        : convenience ? 'Loja de conveniência' : 'Posto de combustível';
    final theme = Theme.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(
                  radius: 25,
                  child: Icon(electric
                      ? Icons.ev_station_rounded
                      : convenience ? Icons.storefront_rounded : Icons.local_gas_station_rounded),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(place.name, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 3),
                    Text(typeLabel, style: theme.textTheme.bodyMedium),
                    Text('${place.distanceKm.toStringAsFixed(1)} km da sua localização',
                        style: theme.textTheme.bodySmall),
                  ],
                )),
              ]),
              const SizedBox(height: 18),
              if (place.brand != null || place.operator != null)
                _profileInfo('Marca / operador', [place.brand, place.operator].whereType<String>().toSet().join(' · ')),
              if (place.address != null) _profileInfo('Endereço', place.address!),
              if (place.openingHours != null) _profileInfo('Funcionamento', place.openingHours!),
              if (place.phone != null) _profileInfo('Telefone', place.phone!),
              if (place.email != null) _profileInfo('E-mail', place.email!),
              if (place.fuelTypes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Combustíveis identificados', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(spacing: 7, runSpacing: 7, children: [
                  for (final type in place.fuelTypes)
                    Chip(visualDensity: VisualDensity.compact, label: Text(type)),
                ]),
              ],
              if (place.prices.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Preços informados no mapa', style: theme.textTheme.titleSmall),
                const SizedBox(height: 6),
                for (final price in place.prices)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('${price['type']}'),
                    trailing: Text('R\$ ${_formatFuelPrice(price['price'])}/${price['unit'] ?? 'L'}',
                        style: theme.textTheme.titleSmall),
                  ),
                Text('Dados colaborativos do OpenStreetMap; confirme no estabelecimento antes de abastecer.',
                    style: theme.textTheme.bodySmall),
              ] else if (!electric && !convenience) ...[
                const SizedBox(height: 12),
                Text('Preço não informado pela fonte de mapas. Consulte a comparação de preços para ver ofertas registradas na API HelpLocal.',
                    style: theme.textTheme.bodySmall),
              ],
              if (place.services.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(electric ? 'Conectores e recursos' : 'Serviços disponíveis', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(spacing: 7, runSpacing: 7, children: [
                  for (final service in place.services)
                    Chip(visualDensity: VisualDensity.compact, label: Text(service)),
                ]),
              ],
              const SizedBox(height: 18),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (place.phone != null && place.phone!.trim().isNotEmpty)
                  FilledButton.icon(
                    onPressed: () => launchUrl(Uri(scheme: 'tel', path: place.phone!.replaceAll(RegExp(r'[^+0-9]'), ''))),
                    icon: const Icon(Icons.call),
                    label: const Text('Ligar'),
                  ),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.https('www.google.com', '/maps/dir/', {
                    'api': '1',
                    'destination': '${place.point.latitude},${place.point.longitude}',
                  }), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.directions),
                  label: const Text('Como chegar'),
                ),
                if (place.website != null)
                  OutlinedButton.icon(
                    onPressed: () => launchUrl(Uri.parse(place.website!), mode: LaunchMode.externalApplication),
                    icon: const Icon(Icons.language),
                    label: const Text('Site'),
                  ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  String _formatFuelPrice(dynamic raw) {
    final value = raw is num ? raw.toDouble() : double.tryParse('$raw');
    return value == null ? 'Não informado' : value.toStringAsFixed(2).replaceAll('.', ',');
  }

  Widget _profileInfo(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 9),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 105, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
      Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyMedium)),
    ]),
  );

}
