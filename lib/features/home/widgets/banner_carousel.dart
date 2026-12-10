import 'package:carousel_slider/carousel_slider.dart';
import 'package:dots_indicator/dots_indicator.dart';
import 'package:flutter/material.dart' hide Banner;

import '../../../core/layout/window_class.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../content/domain/content.dart';

/// Carousel de banners promocionais da home.
///
/// Com `image_url` o banner mostra só a arte (título como rótulo de
/// acessibilidade). Sem imagem, enquanto carrega ou se falhar, o banner é
/// desenhado em código (gradiente + título + ícone por tag).
class BannerCarousel extends StatefulWidget {
  const BannerCarousel({super.key, required this.banners});

  final List<Banner> banners;

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        CarouselSlider(
          items: [
            for (final banner in widget.banners) _BannerCard(banner: banner),
          ],
          options: CarouselOptions(
            height: 148,
            // Ecrãs largos: cartão e meio à vista, em vez de um banner
            // esticado a toda a largura.
            viewportFraction: switch (widthClassFor(paneWidthOf(context))) {
              WidthClass.expanded => 0.6,
              WidthClass.medium => 0.8,
              WidthClass.compact => 0.92,
            },
            enlargeCenterPage: true,
            enlargeFactor: 0.18,
            // Sem autoplay por decisão: animação infinita atrapalha testes
            // e distrai; o utilizador desliza.
            onPageChanged: (i, _) => setState(() => _index = i),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DotsIndicator(
          dotsCount: widget.banners.length,
          position: _index.toDouble(),
          decorator: const DotsDecorator(
            color: AppColors.greyLight,
            activeColor: AppColors.tealDark,
            size: Size(7, 7),
            activeSize: Size(20, 7),
            activeShape: StadiumBorder(),
          ),
        ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner});

  final Banner banner;

  static const _styles = <String, (List<Color>, IconData)>{
    'ofertas': (
      AppGradients.promo,
      Icons.local_offer_rounded,
    ),
    'combustivel': (
      AppGradients.teal,
      Icons.local_gas_station_rounded,
    ),
    'checklist': (
      AppGradients.ink,
      Icons.checklist_rounded,
    ),
    'novidades': (
      AppGradients.teal,
      Icons.storefront_rounded,
    ),
    'recompensas': (
      AppGradients.rewards,
      Icons.card_giftcard_rounded,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (colors, icon) =
        _styles[banner.tag] ??
        (AppGradients.teal, Icons.campaign_rounded);
    final image = banner.imageUrl;

    // Versão desenhada em código: gradiente + título + ícone. É o que se
    // vê quando não há imagem, enquanto carrega, ou se falhar.
    final fallback = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              banner.title,
              style: AppTypography.headline.copyWith(
                color: Colors.white,
                fontSize: 20,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Icon(icon, size: 52, color: Colors.white.withValues(alpha: 0.85)),
        ],
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: image == null || image.isEmpty
          ? fallback
          // Com imagem, a arte fala por si: sem texto por cima.
          : Image.network(
              image,
              width: double.infinity,
              fit: BoxFit.cover,
              semanticLabel: banner.title,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : fallback,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
