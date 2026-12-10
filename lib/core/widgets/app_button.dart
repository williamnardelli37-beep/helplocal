import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum AppButtonVariant {
  /// Tinta escura — CTA principal do ecrã (ex.: ENTRAR, COMPARAR).
  primary,

  /// Teal da marca — acções positivas secundárias (ex.: ADICIONAR).
  brand,

  /// Fundo teal suave — acções terciárias e de apoio.
  tonal,

  /// Contorno — acções neutras (ex.: Gerar checklist, Compartilhar).
  outline,
}

/// Botão pill de altura fixa (56) — um CTA principal por ecrã.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.expanded = true,
    this.loading = false,
    this.dense = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool expanded;
  final bool loading;

  /// Dentro de cartões (ADICIONAR): 44 de altura e menos margem interior,
  /// para o rótulo não ter de encolher em telefones de 360–390.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (variant) {
      AppButtonVariant.primary => (
        AppColors.ink,
        Colors.white,
        BorderSide.none,
      ),
      AppButtonVariant.brand => (AppColors.tealStrong, Colors.white, BorderSide.none),
      AppButtonVariant.tonal => (
        AppColors.tealSoft,
        AppColors.tealDark,
        BorderSide.none,
      ),
      AppButtonVariant.outline => (
        Colors.transparent,
        AppColors.ink,
        const BorderSide(color: AppColors.outline, width: 1.4),
      ),
    };

    final child = loading
        ? SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: fg),
                const SizedBox(width: 8),
              ],
              // Com texto grande ou ecrã estreito o rótulo encolhe em vez
              // de transbordar.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTypography.button.copyWith(color: fg),
                  ),
                ),
              ),
            ],
          );

    final button = ElevatedButton(
      onPressed: loading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: loading ? bg : AppColors.outline,
        side: side == BorderSide.none ? null : side,
        minimumSize: expanded
            ? Size.fromHeight(dense ? 44 : 56)
            : Size(0, dense ? 44 : 56),
        padding: EdgeInsets.symmetric(horizontal: dense ? 12 : 24),
        elevation: 0,
        shape: const StadiumBorder(),
      ),
      child: child,
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
