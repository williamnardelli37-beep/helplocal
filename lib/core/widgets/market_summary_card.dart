import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_layout.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'market_logo.dart';

/// Cartão-resumo do estabelecimento (perfil do mercado/posto do PDF):
/// foto, nome, endereço, horário, avaliação, frescura dos preços e
/// acções rápidas (ligar / como chegar / partilhar).
class MarketSummaryCard extends StatelessWidget {
  const MarketSummaryCard({
    super.key,
    required this.name,
    required this.address,
    this.hours,
    this.rating,
    this.ratingCount,
    this.pricesFreshnessText,
    this.callLabel = 'Ligar',
    this.directionsLabel = 'Como chegar',
    this.shareLabel = 'Partilhar',
    this.coverUrl,
    this.logoUrl,
    this.onCall,
    this.onDirections,
    this.onShare,
  });

  final String name;
  final String address;
  final String? hours;

  /// 0–5.
  final double? rating;
  final int? ratingCount;

  /// Ex.: `Preços atualizados há 2 h` — frescura dos preços (i18n
  /// injectado por quem usa).
  final String? pricesFreshnessText;
  final String callLabel;
  final String directionsLabel;
  final String shareLabel;
  /// Capa do estabelecimento (3:1). Sem ela, uma faixa suave com o
  /// logótipo ao centro.
  final String? coverUrl;

  /// Logótipo: ao centro da faixa sem capa; num círculo sobre a borda de
  /// baixo quando há capa.
  final String? logoUrl;

  bool get _logoOverCover =>
      (coverUrl?.isNotEmpty ?? false) && (logoUrl?.isNotEmpty ?? false);
  final VoidCallback? onCall;
  final VoidCallback? onDirections;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecorations.card,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Cover(coverUrl: coverUrl, logoUrl: logoUrl),
          // Com capa, o logótipo sobrepõe-se à borda de baixo.
          if (_logoOverCover) const SizedBox(height: _Cover.logoOverlap),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppTypography.title),
                const SizedBox(height: AppSpacing.sm),
                _InfoRow(icon: Icons.place_outlined, text: address),
                if (hours != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _InfoRow(icon: Icons.schedule_rounded, text: hours!),
                ],
                if (rating != null || pricesFreshnessText != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  // Avaliação à esquerda e frescura dos preços à direita;
                  // quando não cabem lado a lado, a frescura desce.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    children: [
                      if (rating != null)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RatingStars(rating: rating!),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              ratingCount == null
                                  ? rating!.toStringAsFixed(1)
                                  : '${rating!.toStringAsFixed(1)} ($ratingCount)',
                              style: AppTypography.caption
                                  .copyWith(color: AppColors.inkSoft),
                            ),
                          ],
                          ),
                        ),
                      if (pricesFreshnessText != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.priceBestSoft,
                            borderRadius:
                                BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            pricesFreshnessText!,
                            style: AppTypography.label.copyWith(
                                color: AppColors.priceBest, fontSize: 11),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    _QuickAction(
                        icon: Icons.call_rounded,
                        label: callLabel,
                        onTap: onCall),
                    const SizedBox(width: AppSpacing.md),
                    _QuickAction(
                        icon: Icons.directions_rounded,
                        label: directionsLabel,
                        onTap: onDirections),
                    const SizedBox(width: AppSpacing.md),
                    _QuickAction(
                        icon: Icons.share_rounded,
                        label: shareLabel,
                        onTap: onShare),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Estrelas de avaliação (0–5, com meia estrela).
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.size = 16});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final icon = rating >= i + 1
            ? Icons.star_rounded
            : rating > i
                ? Icons.star_half_rounded
                : Icons.star_outline_rounded;
        return Icon(icon, size: size, color: AppColors.warning);
      }),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.grey),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text, style: AppTypography.caption)),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              children: [
                Icon(icon, size: 22, color: AppColors.tealDark),
                const SizedBox(height: AppSpacing.xs),
                Text(label,
                    style: AppTypography.label.copyWith(fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Capa do cartão: a imagem do estabelecimento, ou a faixa com o logótipo.
class _Cover extends StatelessWidget {
  const _Cover({required this.coverUrl, required this.logoUrl});

  final String? coverUrl;
  final String? logoUrl;

  static const _logoSize = 64.0;

  /// Largura de descodificação: a do ecrã (o cartão nunca passa da
  /// coluna de conteúdo), em píxeis físicos.
  static int _decodeWidth(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width.clamp(0, AppLayout.maxContentWidth);
    return (width * media.devicePixelRatio).round();
  }

  /// Quanto o logótipo desce abaixo da capa.
  static const logoOverlap = _logoSize / 2;

  @override
  Widget build(BuildContext context) {
    final cover = coverUrl;
    final hasCover = cover != null && cover.isNotEmpty;
    final hasLogo = logoUrl?.isNotEmpty ?? false;
    const band = ColoredBox(color: AppColors.tealSoft);

    if (!hasCover) {
      return AspectRatio(
        aspectRatio: 2.2,
        child: Container(
          color: AppColors.tealSoft,
          alignment: Alignment.center,
          child: MarketLogo(
            url: logoUrl,
            size: 96,
            fallback: const Icon(Icons.storefront_rounded,
                size: 48, color: AppColors.tealDark),
          ),
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AspectRatio(
          aspectRatio: 3,
          child: Image.network(
            cover,
            fit: BoxFit.cover,
            width: double.infinity,
            // O servidor aceita capas até 4096×4096 (~64 MB em memória):
            // descodifica-se à largura a que é mostrada.
            cacheWidth: _decodeWidth(context),
            // Decorativa: o nome do estabelecimento está logo abaixo.
            excludeFromSemantics: true,
            // Enquanto carrega ou se falhar fica a faixa suave.
            frameBuilder: (context, child, frame, sync) =>
                sync || frame != null ? child : band,
            errorBuilder: (context, error, stack) => band,
          ),
        ),
        if (hasLogo)
          Positioned(
            left: AppSpacing.xl,
            bottom: -logoOverlap,
            child: Container(
              width: _logoSize,
              height: _logoSize,
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                boxShadow: AppShadows.card,
              ),
              child: MarketLogo(
                url: logoUrl,
                size: _logoSize - 6,
                fallback: const Icon(Icons.storefront_rounded,
                    size: 28, color: AppColors.tealDark),
              ),
            ),
          ),
      ],
    );
  }
}
