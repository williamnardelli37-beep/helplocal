import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/adaptive_grid.dart';
import '../../../core/layout/content_width.dart';
import '../../../core/layout/posture.dart';
import '../../../core/layout/sheet_anchor.dart';
import '../../../core/layout/two_pane.dart';
import '../../../core/layout/window_class.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_layout.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_error_view.dart';
import '../../../core/widgets/product_tile.dart';
import '../../../core/widgets/scanner_frame.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../ai_search/ai_search_client.dart';
import '../../cart/application/cart_controller.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/product.dart';
import '../application/search_history_controller.dart';

/// Pesquisar: histórico local, chips de categorias da API, resultados
/// com "desde R$ X" (`min_price`) e scanner por EAN.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  static const _debounce = Duration(milliseconds: 300);

  final _controller = TextEditingController();
  Timer? _timer;
  String _query = '';
  int? _categoryId;
  String? _ean;
  final _quantities = <int, int>{};

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    _timer = Timer(_debounce, () {
      if (!mounted) return;
      setState(() {
        _query = value;
        _ean = null;
      });
    });
  }

  void _setQuery(String value, {bool updateField = false}) {
    _timer?.cancel();
    setState(() {
      _query = value;
      _ean = null;
    });
    if (updateField) {
      _controller.text = value;
      _controller.selection =
          TextSelection.collapsed(offset: value.length);
    }
  }

  Future<void> _openScanner() async {
    final l10n = AppLocalizations.of(context);
    // Flex mode: a folha ocupa o ecrã para a câmara ficar na metade de
    // cima (A6).
    final flex =
        postureOf(context).kind == PostureKind.halfOpenedHorizontal;
    final ean = await showModalBottomSheet<String>(
      context: context,
      anchorPoint: anchorOf(context),

      // Navegador de topo: as metades da dobra são calculadas na janela

      // inteira (o do separador começa depois da rail).

      useRootNavigator: true,
      isScrollControlled: flex,
      useSafeArea: flex,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) => _ScannerSheet(title: l10n.scanTitle),
    );
    if (ean == null || !mounted) return;
    _timer?.cancel();
    setState(() {
      _query = '';
      _ean = ean;
    });
    _controller.text = ean;
    _controller.selection = TextSelection.collapsed(offset: ean.length);
  }

  bool get _searching =>
      _query.trim().isNotEmpty || _categoryId != null || _ean != null;

  SearchQuery get _searchQuery =>
      (q: _query.trim(), categoryId: _categoryId, ean: _ean);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(categoriesProvider).value ?? const [];

    // Scanner: o 1.º resultado do EAN entra no histórico.
    if (_ean != null) {
      ref.listen(productSearchProvider(_searchQuery), (_, next) {
        final first = next.value?.items.firstOrNull;
        if (first != null) {
          ref.read(searchHistoryProvider.notifier).add(first.name);
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navSearch),
        actions: [
          IconButton(
            tooltip: 'Buscar produtos online',
            onPressed: () => context.push('/ia'),
            icon: const Icon(Icons.travel_explore_rounded),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                contentPadding(context, maxWidth: AppLayout.maxGridWidth),
            child: AppSearchBar(
              controller: _controller,
              hint: l10n.searchProductsHint,
              onChanged: _onChanged,
              onSubmitted: (value) {
                _setQuery(value);
                ref.read(searchHistoryProvider.notifier).add(value);
              },
              onScanTap: _openScanner,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding:
                  contentPadding(context, maxWidth: AppLayout.maxGridWidth),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length + 1,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, i) {
                final category = i == 0 ? null : categories[i - 1];
                return ChoiceChip(
                  label: Text(category?.name ?? l10n.allCategories),
                  selected: _categoryId == category?.id,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: 6),
                  onSelected: (_) =>
                      setState(() => _categoryId = category?.id),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: _searching
                ? _ResultsList(
                    query: _searchQuery,
                    quantities: _quantities,
                    onQuantityChanged: (id, qty) =>
                        setState(() => _quantities[id] = qty),
                  )
                : _HistoryList(onTapTerm: (term) {
                    _setQuery(term, updateField: true);
                  }),
          ),
        ],
      ),
    );
  }
}

// ── Histórico ────────────────────────────────────────────────────────────

class _HistoryList extends ConsumerWidget {
  const _HistoryList({required this.onTapTerm});

  final ValueChanged<String> onTapTerm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final history = ref.watch(searchHistoryProvider).value ?? const [];

    if (history.isEmpty) return const SizedBox.shrink();

    return ListView(
      padding: contentPadding(context, maxWidth: AppLayout.maxGridWidth),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.lastSearches.toUpperCase(),
              style: AppTypography.label
                  .copyWith(color: AppColors.grey, letterSpacing: 1),
            ),
            TextButton.icon(
              onPressed: () =>
                  ref.read(searchHistoryProvider.notifier).clear(),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: Text(l10n.clearHistory),
            ),
          ],
        ),
        for (final term in history)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history_rounded,
                color: AppColors.grey, size: 22),
            title: Text(term, style: AppTypography.body),
            trailing: IconButton(
              icon: const Icon(Icons.close_rounded,
                  color: AppColors.grey, size: 20),
              onPressed: () =>
                  ref.read(searchHistoryProvider.notifier).remove(term),
            ),
            onTap: () => onTapTerm(term),
          ),
      ],
    );
  }
}

// ── Resultados ───────────────────────────────────────────────────────────

class _ResultsList extends ConsumerWidget {
  const _ResultsList({
    required this.query,
    required this.quantities,
    required this.onQuantityChanged,
  });

  final SearchQuery query;
  final Map<int, int> quantities;
  final void Function(int productId, int qty) onQuantityChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A pesquisa ao vivo é a fonte única de resultados textuais em todo o app.
    // Categorias sem termo continuam usando o catálogo configurado da API.
    final onlineQuery = (query.ean ?? query.q).trim();
    if (onlineQuery.isNotEmpty) {
      return _OnlineResultsList(
        query: onlineQuery,
        quantities: quantities,
        onQuantityChanged: onQuantityChanged,
      );
    }
    final l10n = AppLocalizations.of(context);
    final results = ref.watch(productSearchProvider(query));

    return results.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AsyncErrorView(
        error: e,
        onRetry: () => ref.invalidate(productSearchProvider(query)),
      ),
      data: (page) {
        final products = page.items;
        if (products.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.search_off_rounded,
                    size: 56, color: AppColors.grey),
                const SizedBox(height: AppSpacing.lg),
                Text(l10n.noResultsTitle, style: AppTypography.title),
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.noResultsBody, style: AppTypography.body),
              ],
            ),
          );
        }

        final padding = contentPadding(context,
            bottom: AppSpacing.xxl, maxWidth: AppLayout.maxGridWidth);
        final pane = paneWidthOf(context);
        final columns =
            gridColumnsFor(pane - padding.horizontal, widthClassFor(pane));
        final rows = gridRowCount(products.length, columns);

        Widget tile(int i) {
          final product = products[i];
          final qty = quantities[product.id] ?? 1;
          return ProductTile(
            name: product.name,
            imageUrl: product.imageUrl,
            caption: product.minPrice == null
                ? null
                : l10n.fromPrice(formatMoney(product.minPrice)),
            quantity: qty,
            onQuantityChanged: (v) => onQuantityChanged(product.id, v),
            onAdd: () => _add(context, ref, product, qty),
          );
        }

        // Uma linha por item: em telefones um produto, em ecrãs largos
        // uma linha da grelha (a lista continua preguiçosa).
        return ListView.separated(
          padding: padding,
          itemCount: rows + (page.hasMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, row) {
            if (row == rows) {
              return Center(
                child: TextButton.icon(
                  onPressed: () => ref
                      .read(productSearchProvider(query).notifier)
                      .loadMore(),
                  icon: const Icon(Icons.expand_more_rounded),
                  label: Text(l10n.loadMore),
                ),
              );
            }
            final first = row * columns;
            return GridRow(
              columns: columns,
              children: [
                for (var i = first;
                    i < first + columns && i < products.length;
                    i++)
                  tile(i),
              ],
            );
          },
        );
      },
    );
  }

  void _add(BuildContext context, WidgetRef ref, Product product, int qty) {
    final l10n = AppLocalizations.of(context);
    ref.read(cartControllerProvider.notifier).add(product, qty);
    // Como no mockup v1, o histórico guarda nomes de produtos.
    ref.read(searchHistoryProvider.notifier).add(product.name);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.addedToCart(product.name))));
  }
}

/// Resultados da pesquisa ao vivo local, convertidos para o modelo do carrinho.
class _OnlineResultsList extends ConsumerWidget {
  const _OnlineResultsList({
    required this.query,
    required this.quantities,
    required this.onQuantityChanged,
  });

  final String query;
  final Map<int, int> quantities;
  final void Function(int productId, int qty) onQuantityChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(aiProductSearchProvider(query));
    return result.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AsyncErrorView(
        error: error,
        onRetry: () => ref.invalidate(aiProductSearchProvider(query)),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Nenhum produto correspondente foi encontrado nas fontes online.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final products = items.map(_toCartProduct).toList(growable: false);
        return ListView.separated(
          padding: contentPadding(context,
              bottom: AppSpacing.xxl, maxWidth: AppLayout.maxGridWidth),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            final item = items[index];
            final product = products[index];
            final qty = quantities[product.id] ?? 1;
            final price = item.price == null
                ? item.source
                : 'R\$ ${item.price!.toStringAsFixed(2).replaceAll('.', ',')} • ${item.source}';
            return ProductTile(
              name: item.title,
              imageUrl: item.image,
              caption: price,
              quantity: qty,
              onQuantityChanged: (value) =>
                  onQuantityChanged(product.id, value),
              onAdd: () {
                ref.read(cartControllerProvider.notifier).add(product, qty, localOnly: true);
                ref.read(searchHistoryProvider.notifier).add(product.name);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                    content: Text('${product.name} adicionado ao carrinho'),
                  ));
              },
            );
          },
        );
      },
    );
  }

  Product _toCartProduct(AiProduct item) => Product(
        id: externalCartProductId('${item.source}|${item.id}'),
        name: item.title,
        imageUrl: item.image,
        minPrice: item.price?.toStringAsFixed(2),
        sourceLabel: item.source,
      );
}

// ── Scanner (simulado) ───────────────────────────────────────────────────

class _ScannerSheet extends StatefulWidget {
  const _ScannerSheet({required this.title});

  final String title;

  @override
  State<_ScannerSheet> createState() => _ScannerSheetState();
}

class _ScannerSheetState extends State<_ScannerSheet> {
  /// EAN do arroz Tio João — o código "lido" enquanto não há câmara
  /// (`mobile_scanner` entra numa fase seguinte).
  static const simulatedEan = '7893500020158';

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2000), () {
      if (!mounted) return;
      Navigator.of(context).pop(simulatedEan);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frame = ScannerFrame(hint: AppLocalizations.of(context).scanHint);
    final title = Text(widget.title,
        textAlign: TextAlign.center, style: AppTypography.title);
    // Flip meio aberto (A6): a câmara na metade de cima, o texto na de
    // baixo, sem nada por cima da dobra.
    if (postureOf(context).kind == PostureKind.halfOpenedHorizontal) {
      return TwoPane.vertical(
        top: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AspectRatio(aspectRatio: 1, child: frame),
          ),
        ),
        bottom: Center(child: title),
      );
    }
    return SafeArea(
      child: SingleChildScrollView(
        // Folha (até 640 dp): margem própria, não a da janela inteira.
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            title,
            const SizedBox(height: AppSpacing.lg),
            frame,
          ],
        ),
      ),
    );
  }
}
