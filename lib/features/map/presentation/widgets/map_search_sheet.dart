import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/market_logo.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../markets/domain/market.dart';

/// Folha de pesquisa de mercados e postos pelo nome; devolve o escolhido.
/// [anchorPoint]: centro do mapa — num dobrável meio aberto a folha abre
/// na metade do mapa, não por cima da lista.
Future<Market?> showMapSearchSheet(
  BuildContext context, {
  required List<Market> places,
  Offset? anchorPoint,
}) {
  return showModalBottomSheet<Market>(
    context: context,
    anchorPoint: anchorPoint,

    // Navegador de topo: as metades da dobra são calculadas na janela

    // inteira (o do separador começa depois da rail).

    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (context) => _MapSearchSheet(places: places),
  );
}

class _MapSearchSheet extends StatefulWidget {
  const _MapSearchSheet({required this.places});

  final List<Market> places;

  @override
  State<_MapSearchSheet> createState() => _MapSearchSheetState();
}

class _MapSearchSheetState extends State<_MapSearchSheet> {
  String _query = '';

  List<Market> get _results {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.places;
    return [
      for (final p in widget.places)
        if (p.name.toLowerCase().contains(q) ||
            p.tradeName.toLowerCase().contains(q) ||
            p.address.display.toLowerCase().contains(q))
          p,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final results = _results;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen,
                    AppSpacing.screen, AppSpacing.screen, AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.mapSearch, style: AppTypography.title),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      hint: l10n.mapSearchHint,
                      icon: Icons.search_rounded,
                      textInputAction: TextInputAction.search,
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: results.isEmpty
                    ? Center(
                        child: Text(l10n.mapSearchEmpty,
                            style: AppTypography.body
                                .copyWith(color: AppColors.grey)),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.screen),
                        itemCount: results.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, i) {
                          final p = results[i];
                          return Material(
                            color: AppColors.surface,
                            borderRadius:
                                BorderRadius.circular(AppRadius.md),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                              ),
                              leading: MarketLogo(
                                url: p.logoUrl,
                                size: 40,
                                fallback: CircleAvatar(
                                  backgroundColor: (p.isFuelStation
                                          ? AppTints.fuel
                                          : AppTints.grocery)
                                      .background,
                                  foregroundColor: (p.isFuelStation
                                          ? AppTints.fuel
                                          : AppTints.grocery)
                                      .foreground,
                                  child: Icon(p.isFuelStation
                                      ? Icons.local_gas_station_rounded
                                      : Icons.storefront_rounded),
                                ),
                              ),
                              title: Text(p.tradeName,
                                  style: AppTypography.bodyStrong,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              subtitle: Text(p.address.display,
                                  style: AppTypography.caption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              onTap: () => Navigator.of(context).pop(p),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
