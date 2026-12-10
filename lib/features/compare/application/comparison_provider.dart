import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/compare_repository.dart';
import 'compare_origin.dart';

/// `POST /compare` para os itens seleccionados do carrinho. A chave é a
/// forma canónica `"12:2,15:1"` ([CompareItem.keyOf]).
final comparisonProvider =
    FutureProvider.autoDispose.family<Comparison, String>((ref, key) => ref
        .watch(compareRepositoryProvider)
        .compare(CompareItem.fromKey(key),
            origin: ref.watch(compareApiOriginProvider)));
