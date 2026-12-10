import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paged.dart';
import '../data/catalog_repository.dart';

final categoriesProvider = FutureProvider<List<Category>>(
    (ref) => ref.watch(catalogRepositoryProvider).categories());

/// Pesquisa de produtos: `q` (texto), `categoryId` (chip) ou `ean`
/// (scanner). Records têm igualdade estrutural — servem de chave.
typedef SearchQuery = ({String q, int? categoryId, String? ean});

/// 1.ª página + "carregar mais" (cursor).
class ProductSearchController extends AsyncNotifier<Paged<Product>> {
  ProductSearchController(this.query);

  final SearchQuery query;
  bool _loadingMore = false;

  Future<Paged<Product>> _fetch({String? cursor}) =>
      ref.read(catalogRepositoryProvider).searchProducts(
          q: query.q, categoryId: query.categoryId, ean: query.ean, cursor: cursor);

  @override
  Future<Paged<Product>> build() => _fetch();

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _loadingMore) return;
    _loadingMore = true;
    try {
      state = AsyncData(current.append(await _fetch(cursor: current.nextCursor)));
    } finally {
      _loadingMore = false;
    }
  }
}

final productSearchProvider = AsyncNotifierProvider.autoDispose.family<
    ProductSearchController, Paged<Product>, SearchQuery>(
  ProductSearchController.new,
);
