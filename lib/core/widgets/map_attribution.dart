import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Atribuição obrigatória dos tiles, no canto inferior direito do mapa.
/// Substitui o `SimpleAttributionWidget` do flutter_map, que transbordava
/// em ecrãs estreitos e mostrava o prefixo técnico "flutter_map |".
class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key, required this.source});

  /// Ex.: "OpenStreetMap contributors".
  final String source;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              '© $source',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption
                  .copyWith(fontSize: 11, color: AppColors.inkSoft),
            ),
          ),
        ),
      ),
    );
  }
}
