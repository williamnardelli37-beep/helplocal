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
import '../../shopping/presentation/shopping_ai_panel.dart';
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

  Future<void> _confirmClear(BuildContext context, CartController controller) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Limpar minha lista?'),
        content: const Text('Todos os produtos e quantidades serão removidos da lista.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Limpar lista'),
          ),
        ],
      ),
    );
    if (confirmed == true) await controller.clear();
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
        title: const Text('Minha lista'),
        actions: [
          IconButton(
            tooltip: 'Adicionar produtos',
            onPressed: () => context.go(AppRoutes.search),
            icon: const Icon(Icons.add_shopping_cart_rounded),
          ),
          if (cart.items.isNotEmpty)
            IconButton(
              tooltip: 'Limpar minha lista',
              onPressed: () => _confirmClear(context, controller),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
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
          ? SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.sizeOf(context).height -
                      kToolbarHeight - MediaQuery.paddingOf(context).vertical -
                      AppSpacing.xxl,
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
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
                    const ShoppingAiPanel(
                      title: 'Assistente de compras',
                      message: 'Adicione produtos à sua cesta. A mesma IA da comparação vai avaliar os preços e a cesta completa; a distância será usada para desempatar e indicar onde compensa comprar.',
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
                    itemCount: cart.items.length + 1,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        return ShoppingAiPanel(
                          title: 'Assistente de compras',
                          message: 'A mesma IA analisa sua cesta na comparação, considera o preço total e a cesta completa; usa a distância para desempatar e indicar qual mercado compensa mais.',
                          actionLabel: 'Analisar minha cesta',
                          onAction: cart.selectedItems.isEmpty
                              ? null
                              : () => context.openDetail(AppRoutes.compare),
                        );
                      }
                      final item = cart.items[i - 1];
                      final id = item.productId;
                      return CartItemTile(
                        productId: id,
                        name: item.product.name,
                        imageUrl: item.product.imageUrl,
                        subtitle: [
                          if (item.product.sourceLabel?.isNotEmpty == true)
                            item.product.sourceLabel!,
                          if (item.product.minPrice != null)
                            formatCents(moneyToCents(item.product.minPrice)),
                        ].join(' • '),
                        localOnly: item.localOnly,
                        quantity: item.quantity,
                        selected: cart.selected.contains(id),
                        onSelectedChanged: item.localOnly
                            ? (_) {}
                            : (_) => controller.toggleSelected(id),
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
