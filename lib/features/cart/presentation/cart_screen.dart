import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/navigation_ext.dart';
import '../../../core/layout/content_width.dart';
import '../../../core/layout/sheet_anchor.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/product_tile.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../compare/application/compare_history_controller.dart';
import '../application/cart_controller.dart';

/// Carrinho no servidor (E2) com estado optimista: checkbox de
/// comparação, quantidade, swipe-to-delete e rodapé com COMPARAR.
class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  void _openHistory(BuildContext context, List<CompareEntry> entries) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      anchorPoint: anchorOf(context),

      // Navegador de topo: as metades da dobra são calculadas na janela

      // inteira (o do separador começa depois da rail).

      useRootNavigator: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          // Folha (até 640 dp): margem própria, não a da janela inteira.
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.compareHistoryTitle, style: AppTypography.title),
              const SizedBox(height: AppSpacing.lg),
              if (entries.isEmpty)
                Text(l10n.cartEmptyBody, style: AppTypography.caption)
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, i) {
                      final e = entries[i];
                      final when =
                          '${e.when.day.toString().padLeft(2, '0')}/'
                          '${e.when.month.toString().padLeft(2, '0')} '
                          '${e.when.hour.toString().padLeft(2, '0')}:'
                          '${e.when.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.receipt_long_rounded,
                            color: AppColors.tealDark),
                        title: Text(
                          l10n.compareHistoryEntry(e.itemCount,
                              e.bestTradeName, formatCents(e.bestTotalCents)),
                          style: AppTypography.body,
                        ),
                        subtitle:
                            Text(when, style: AppTypography.caption),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cart = ref.watch(cartControllerProvider).value ?? const CartState();
    final history = ref.watch(compareHistoryProvider).value ?? const [];
    final controller = ref.read(cartControllerProvider.notifier);

    // Escrita falhada no servidor: o snapshot já voltou; avisa.
    ref.listen(cartSyncErrorProvider, (prev, next) {
      if (prev != null && next != prev) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.cartSyncError)));
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navCart),
        actions: [
          // Ícone com contador: o rótulo por extenso cortava o título.
          IconButton(
            tooltip: l10n.compareHistoryButton(history.length),
            onPressed: () => _openHistory(context, history),
            icon: Badge(
              isLabelVisible: history.isNotEmpty,
              label: Text('${history.length}'),
              backgroundColor: AppColors.tealDark,
              child: const Icon(Icons.history_rounded),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: cart.items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.tealSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.shopping_cart_outlined,
                          size: 44, color: AppColors.tealDark),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(l10n.cartEmptyTitle, style: AppTypography.title),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.cartEmptyBody,
                      style: AppTypography.body,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: l10n.goSearchProducts,
                      variant: AppButtonVariant.tonal,
                      expanded: false,
                      icon: Icons.search_rounded,
                      onPressed: () => context.go(AppRoutes.search),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: contentPadding(
                      context,
                      top: AppSpacing.screen,
                      bottom: AppSpacing.screen,
                    ),
                    itemCount: cart.items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, i) {
                      final item = cart.items[i];
                      final id = item.productId;
                      return CartItemTile(
                        name: item.product.name,
                        imageUrl: item.product.imageUrl,
                        quantity: item.quantity,
                        selected: cart.selected.contains(id),
                        onSelectedChanged: (_) =>
                            controller.toggleSelected(id),
                        onQuantityChanged: (qty) =>
                            controller.setQuantity(id, qty),
                        onDelete: () => controller.remove(id),
                      );
                    },
                  ),
                ),
                // Rodapé fixo: seleccionar tudo + total + COMPARAR.
                Container(
                  padding: contentPadding(
                    context,
                    top: AppSpacing.md,
                    bottom: AppSpacing.lg,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    boxShadow: AppShadows.floating,
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value: cart.allSelected,
                              onChanged: (v) =>
                                  controller.selectAll(v ?? false),
                              activeColor: AppColors.teal,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6)),
                            ),
                            Expanded(
                              child: Text(l10n.selectAll,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.body),
                            ),
                            Flexible(
                              child: Text(
                                l10n.totalItemsLabel(cart.totalItems),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: AppTypography.bodyStrong,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: l10n.compareButton,
                          onPressed: cart.selectedItems.isEmpty
                              ? null
                              : () => context.openDetail(AppRoutes.compare),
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
