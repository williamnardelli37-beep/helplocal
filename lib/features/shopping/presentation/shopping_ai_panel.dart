import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Painel visual reutilizado no carrinho e na comparação para manter a mesma
/// experiência do assistente de compras.
class ShoppingAiPanel extends StatelessWidget {
  const ShoppingAiPanel({super.key, required this.title, required this.message,
    this.actionLabel, this.onAction, this.recommended = false});

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool recommended;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: recommended ? AppColors.priceBestSoft : AppColors.tealSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: recommended ? AppColors.priceBest.withValues(alpha: .18) : AppColors.teal.withValues(alpha: .18)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .8), borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.auto_awesome_rounded, color: recommended ? AppColors.priceBest : AppColors.tealDark),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(title, style: AppTypography.bodyStrong.copyWith(color: AppColors.ink))),
          Text('IA', style: AppTypography.caption.copyWith(color: recommended ? AppColors.priceBest : AppColors.tealDark, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: AppSpacing.sm),
        Text(message, style: AppTypography.body.copyWith(color: AppColors.inkSoft, height: 1.4)),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: Text(actionLabel!, style: const TextStyle(fontWeight: FontWeight.w700)),
              style: TextButton.styleFrom(foregroundColor: recommended ? AppColors.priceBest : AppColors.tealDark, padding: EdgeInsets.zero),
            ),
          ),
        ],
      ]),
    );
  }
}
