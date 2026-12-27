import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/money.dart';
import '../../ai_search/ai_search_client.dart';
import '../../cart/application/cart_controller.dart';
import '../../catalog/domain/product.dart';

/// Mercados com catálogo online consultável.
const catalogStores = {'Zaffari', 'Andreazza', 'Carrefour'};

/// Produtos do catálogo online de um mercado.
class CatalogProducts extends ConsumerStatefulWidget {
  const CatalogProducts({super.key, required this.store, required this.query});
  final String store;
  final String query;

  @override
  ConsumerState<CatalogProducts> createState() => _CatalogProductsState();
}

class _CatalogProductsState extends ConsumerState<CatalogProducts> {
  String _category = 'arroz';
  final _cache = <String, Future<List<AiProduct>>>{};

  Future<List<AiProduct>> _load(String term) => _cache.putIfAbsent(term, () async {
        final found = await ref
            .read(aiSearchClientProvider)
            .searchProducts(term, interpret: false);
        return [
          for (final p in found)
            if (p.source.startsWith(widget.store)) p,
        ];
      });

  Future<void> _add(AiProduct p) async {
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(cartControllerProvider.notifier).add(
          Product(
            id: p.catalogProductId ?? externalCartProductId('${p.source}|${p.id}'),
            name: p.title,
            imageUrl: p.image,
            minPrice: p.price?.toStringAsFixed(2),
            sourceLabel: p.source,
          ),
          1,
          localOnly: p.catalogProductId == null,
        );
    messenger.showSnackBar(const SnackBar(content: Text('Adicionado à lista.')));
  }

  @override
  Widget build(BuildContext context) {
    final term = widget.query.trim().length < 2 ? _category : widget.query.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: 8, children: [
          for (final c in const ['arroz', 'feijão', 'leite', 'café', 'óleo'])
            ChoiceChip(
              label: Text(c),
              selected: term == c,
              onSelected: (_) => setState(() => _category = c),
            ),
        ]),
        FutureBuilder<List<AiProduct>>(
          key: ValueKey(term),
          future: _load(term),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                  padding: EdgeInsets.all(24), child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return TextButton(
                onPressed: () => setState(() => _cache.remove(term)),
                child: const Text('Falha na busca. Tentar novamente'),
              );
            }
            final items = snap.data ?? const <AiProduct>[];
            if (items.isEmpty) {
              return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Nada encontrado no ${widget.store} para "$term".'));
            }
            return Column(children: [
              for (final p in items)
                Card(
                  child: ListTile(
                    leading: Image.network(p.image ?? '',
                        width: 48,
                        height: 48,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.shopping_bag_outlined)),
                    title: Text(p.title),
                    subtitle: Text(p.price == null
                        ? 'Sem preço'
                        : formatCents((p.price! * 100).round())),
                    trailing: IconButton(
                      tooltip: 'Adicionar à lista',
                      icon: const Icon(Icons.add_shopping_cart),
                      onPressed: () => _add(p),
                    ),
                  ),
                ),
            ]);
          },
        ),
      ],
    );
  }
}
