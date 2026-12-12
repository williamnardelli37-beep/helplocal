import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/application/auth_controller.dart';
import '../../catalog/domain/product.dart';
import '../../compare/domain/comparison.dart';
import '../data/cart_repository.dart';


/// IDs determinísticos e negativos para itens vindos de catálogos externos.
/// O sinal negativo impede colisão semântica com IDs do catálogo da API.
int externalCartProductId(String sourceId) {
  var hash = 0x811c9dc5;
  for (final unit in sourceId.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return -((hash & 0x7fffffff) + 1);
}

/// Estado do carrinho: itens (produto + quantidade) e quais entram na
/// comparação. `selected` é estado de UI e fica só no telemóvel.
class CartState {
  const CartState({this.items = const [], this.selected = const {}});

  final List<CartItem> items;
  final Set<int> selected;

  int get totalItems => items.fold(0, (a, i) => a + i.quantity);

  CartItem? item(int productId) =>
      items.where((i) => i.productId == productId).firstOrNull;

  /// Itens seleccionados para `POST /compare`.
  List<CompareItem> get selectedItems => [
        for (final i in items)
          if (!i.localOnly && selected.contains(i.productId))
            CompareItem(productId: i.productId, quantity: i.quantity),
      ];

  bool get allSelected {
    final comparable = items.where((i) => !i.localOnly).toList();
    return comparable.isNotEmpty &&
        comparable.every((i) => selected.contains(i.productId));
  }

  CartState copyWith({List<CartItem>? items, Set<int>? selected}) =>
      CartState(items: items ?? this.items, selected: selected ?? this.selected);
}

/// Sobe quando uma escrita no servidor falha (os ecrãs mostram snackbar).
class CartSyncErrors extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final cartSyncErrorProvider =
    NotifierProvider<CartSyncErrors, int>(CartSyncErrors.new);

/// Carrinho no servidor com estado optimista (E2).
///
/// `build()` devolve a cache local de imediato e reconcilia com `GET /cart`
/// (o servidor ganha para itens sincronizados). Produtos externos ficam
/// apenas na cache; falhas de rede ao adicionar/remover não apagam a lista.
/// Remoções remotas usam tombstones para impedir que itens reapareçam.
///
/// A cache é **por utilizador** (`cart.items.<id>`): sem sessão o estado é
/// vazio e outra conta no mesmo telemóvel nunca vê (nem migra) o carrinho
/// da anterior.
class CartController extends AsyncNotifier<CartState> {
  static const kItemsPrefix = 'cart.items';
  static const kSelectedPrefix = 'cart.selected';
  static const kDeletedPrefix = 'cart.deleted';
  static const debounce = Duration(milliseconds: 300);

  static String itemsKey(int userId) => '$kItemsPrefix.$userId';
  static String selectedKey(int userId) => '$kSelectedPrefix.$userId';
  static String deletedKey(int userId) => '$kDeletedPrefix.$userId';

  final _debounces = <int, Timer>{};
  int? _userId;
  int _serverMutationVersion = 0;

  @override
  Future<CartState> build() async {
    ref.onDispose(_cancelDebounces);
    // Sessão nova/terminada ⇒ carrinho recomeça (rebuild por `select`).
    _userId = ref.watch(authControllerProvider.select((a) => a.value?.user.id));
    final userId = _userId;
    if (userId == null) return const CartState();
    final cached = await _readCache(userId);
    unawaited(_reconcile(cached, version: _serverMutationVersion));
    return cached;
  }

  void _cancelDebounces() {
    for (final t in _debounces.values) {
      t.cancel();
    }
    _debounces.clear();
  }

  CartRepository get _repo => ref.read(cartRepositoryProvider);
  CartState get _current => state.value ?? const CartState();

  Future<CartState> _readCache(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    // Chaves antigas sem utilizador (PR #16): descartadas, nunca migradas.
    await prefs.remove(kItemsPrefix);
    await prefs.remove(kSelectedPrefix);
    final raw = prefs.getString(itemsKey(userId));
    if (raw == null) return const CartState();
    try {
      final decoded = jsonDecode(raw);
      // Formato antigo (`{"p012": 2}`) não tem produto: descarta-se.
      if (decoded is! List) return const CartState();
      final items = [
        for (final e in decoded) CartItem.fromJson(e as Map<String, dynamic>),
      ];
      final savedSelection = prefs.getStringList(selectedKey(userId));
      final selected = savedSelection == null
          ? {for (final i in items) if (!i.localOnly) i.productId}
          : savedSelection.map(int.tryParse).whereType<int>().toSet();
      return CartState(
        items: items,
        selected: selected.where((id) => items.any((i) => i.productId == id)).toSet(),
      );
    } catch (_) {
      return const CartState();
    }
  }

  Future<Set<int>> _readDeletedIds() async {
    final userId = _userId;
    if (userId == null) return {};
    final values = (await SharedPreferences.getInstance())
            .getStringList(deletedKey(userId)) ??
        const <String>[];
    return values.map(int.tryParse).whereType<int>().toSet();
  }

  Future<void> _saveDeletedIds(Set<int> ids) async {
    final userId = _userId;
    if (userId == null) return;
    await (await SharedPreferences.getInstance()).setStringList(
      deletedKey(userId),
      ids.map((id) => '$id').toList(),
    );
  }

  Future<void> _clearDeletedId(int id) async {
    final ids = await _readDeletedIds();
    if (ids.remove(id)) await _saveDeletedIds(ids);
  }

  Future<void> _persist(CartState next) async {
    final userId = _userId;
    if (userId == null) return;
    state = AsyncData(next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        itemsKey(userId), jsonEncode([for (final i in next.items) i.toJson()]));
    await prefs.setStringList(
        selectedKey(userId), [for (final id in next.selected) '$id']);
  }

  /// Servidor ganha; itens novos entram seleccionados.
  Future<void> _applyServer(Cart cart, {CartState? preserve}) async {
    final local = _current;
    final localOnlyById = <int, CartItem>{
      for (final item in preserve?.items ?? const <CartItem>[])
        if (item.localOnly) item.productId: item,
      for (final item in local.items)
        if (item.localOnly) item.productId: item,
    };
    final localOnly = localOnlyById.values.toList();
    final localMetadata = <int, Product>{
      for (final item in preserve?.items ?? const <CartItem>[])
        if (!item.localOnly) item.productId: item.product,
      for (final item in local.items)
        if (!item.localOnly) item.productId: item.product,
    };
    final serverItems = [
      for (final item in cart.items.where((i) => !i.localOnly))
        if (localMetadata[item.productId] case final cachedProduct?)
          CartItem(
            product: item.product.copyWith(
              sourceLabel: cachedProduct.sourceLabel,
              minPrice: item.product.minPrice ?? cachedProduct.minPrice,
            ),
            quantity: item.quantity,
            updatedAt: item.updatedAt,
          )
        else
          item,
    ];
    final ids = {for (final i in serverItems) i.productId};
    final selected = {
      ...local.selected.where(ids.contains),
      ...ids.where((id) => local.item(id) == null),
    };
    // Itens de catálogos externos não existem no catálogo da API.
    // Preserva-os durante a reconciliação para que nunca desapareçam.
    await _persist(CartState(
      items: [...serverItems, ...localOnly],
      selected: selected,
    ));
  }

  Future<void> _reconcile(CartState cached, {required int version}) async {
    try {
      final server = await _repo.get();
      // Uma resposta GET atrasada não pode ressuscitar um item que o
      // utilizador acabou de remover nem apagar uma adição recente.
      if (version != _serverMutationVersion) return;
      final deleted = await _readDeletedIds();
      final visibleServer = Cart(
        items: [for (final item in server.items) if (!deleted.contains(item.productId)) item],
        updatedAt: server.updatedAt,
      );
      // Reenvia remoções pendentes em segundo plano. Mesmo se a rede falhar,
      // os IDs ficam ocultos localmente pelo tombstone persistente.
      for (final id in deleted.toList()) {
        try {
          await _repo.removeItem(id);
          deleted.remove(id);
        } catch (_) {}
      }
      await _saveDeletedIds(deleted);
      if (version != _serverMutationVersion) return;
      final visibleCached = CartState(
        items: [for (final item in cached.items)
          if (item.localOnly || !deleted.contains(item.productId)) item],
        selected: cached.selected.where((id) =>
          cached.items.any((item) => item.productId == id) &&
          !deleted.contains(id)).toSet(),
      );
      final cachedServerItems = visibleCached.items.where((i) => !i.localOnly).toList();
      if (visibleServer.isEmpty && cachedServerItems.isNotEmpty) {
        // Migra somente produtos do catálogo HelpLocal; ofertas externas
        // permanecem locais e nunca são enviadas com IDs artificiais.
        await _applyServer(await _repo.replace(_asItems(visibleCached)), preserve: visibleCached);
      } else {
        await _applyServer(visibleServer, preserve: visibleCached);
      }
    } catch (_) {
      // Sem rede: fica com a cache.
    }
  }

  static List<CompareItem> _asItems(CartState s) => [
        for (final i in s.items)
          if (!i.localOnly)
            CompareItem(productId: i.productId, quantity: i.quantity),
      ];

  /// Adiciona quantidade; itens novos entram seleccionados.
  Future<void> add(Product product, int quantity, {bool localOnly = false}) async {
    if (quantity < 1 || quantity > 99) return;
    final s = _current;
    final existing = s.item(product.id);
    final qty = ((existing?.quantity ?? 0) + quantity).clamp(1, 99).toInt();
    final items = existing == null
        ? [...s.items, CartItem(product: product, quantity: qty, localOnly: localOnly)]
        : [
            for (final i in s.items)
              i.productId == product.id
                  ? CartItem(product: product, quantity: qty, localOnly: i.localOnly || localOnly)
                  : i,
          ];
    final next = CartState(
      items: items,
      selected: localOnly ? s.selected : {...s.selected, product.id},
    );
    if (localOnly || (existing?.localOnly ?? false)) {
      await _persist(next);
      return;
    }

    // A lista não pode perder um produto só porque o servidor está offline
    // ou a conta ainda não pode sincronizar. Em falha, conserva localmente
    // como item não comparável até haver uma origem API válida.
    final snapshot = _current;
    final mutationVersion = ++_serverMutationVersion;
    await _persist(next);
    try {
      await _repo.putItem(product.id, qty);
      if (mutationVersion == _serverMutationVersion) {
        await _clearDeletedId(product.id);
      }
    } catch (_) {
      if (mutationVersion != _serverMutationVersion) return;
      final fallbackItems = [
        for (final item in next.items)
          item.productId == product.id
              ? CartItem(
                  product: item.product,
                  quantity: item.quantity,
                  localOnly: true,
                )
              : item,
      ];
      await _persist(CartState(
        items: fallbackItems.isEmpty ? snapshot.items : fallbackItems,
        selected: {...next.selected}..remove(product.id),
      ));
      ref.read(cartSyncErrorProvider.notifier).bump();
    }
  }

  /// Stepper: aplica já, envia ao servidor com debounce de 300 ms.
  Future<void> setQuantity(int productId, int quantity) async {
    if (quantity < 1 || quantity > 99) return;
    final s = _current;
    final currentItem = s.item(productId);
    if (currentItem == null) return;
    final snapshot = s;
    await _persist(s.copyWith(items: [
      for (final i in s.items)
        i.productId == productId ? i.copyWith(quantity: quantity) : i,
    ]));
    if (currentItem.localOnly) return;
    final mutationVersion = ++_serverMutationVersion;
    _debounces[productId]?.cancel();
    _debounces[productId] = Timer(debounce, () async {
      _debounces.remove(productId);
      try {
        await _repo.putItem(productId, quantity);
      } catch (_) {
        if (mutationVersion == _serverMutationVersion) {
          await _persist(snapshot);
          ref.read(cartSyncErrorProvider.notifier).bump();
        }
      }
    });
  }

  Future<void> remove(int productId) async {
    // Um PUT atrasado do stepper ressuscitaria o item apagado.
    _debounces.remove(productId)?.cancel();
    final s = _current;
    final item = s.item(productId);
    if (item == null) return;
    final next = CartState(
      items: [for (final i in s.items) if (i.productId != productId) i],
      selected: {...s.selected}..remove(productId),
    );
    if (item.localOnly) {
      await _persist(next);
      return;
    }
    // A exclusão visual/local é definitiva mesmo sem rede. O tombstone
    // impede que um GET antigo faça o item reaparecer e permite tentar
    // apagar novamente no próximo carregamento.
    _serverMutationVersion++;
    await _persist(next);
    final deleted = await _readDeletedIds();
    deleted.add(productId);
    await _saveDeletedIds(deleted);
    try {
      // Mantém o tombstone até a próxima reconciliação confirmar que o
      // servidor não devolve mais este produto. Evita corrida com PUT antigo.
      await _repo.removeItem(productId);
    } catch (_) {
      ref.read(cartSyncErrorProvider.notifier).bump();
    }
  }

  Future<void> toggleSelected(int productId) async {
    final s = _current;
    final selected = {...s.selected};
    selected.contains(productId)
        ? selected.remove(productId)
        : selected.add(productId);
    await _persist(s.copyWith(selected: selected));
  }

  Future<void> selectAll(bool value) async {
    final s = _current;
    await _persist(s.copyWith(
        selected: value
            ? {for (final i in s.items) if (!i.localOnly) i.productId}
            : const {}));
  }

  Future<void> clear() async {
    _cancelDebounces();
    final previous = _current;
    _serverMutationVersion++;
    await _persist(const CartState());
    final deleted = await _readDeletedIds();
    deleted.addAll(previous.items.where((i) => !i.localOnly).map((i) => i.productId));
    await _saveDeletedIds(deleted);
    try {
      // Tombstones permanecem até a próxima leitura confirmar a exclusão.
      await _repo.clear();
    } catch (_) {
      ref.read(cartSyncErrorProvider.notifier).bump();
    }
  }
}

final cartControllerProvider =
    AsyncNotifierProvider<CartController, CartState>(CartController.new);

/// Total de itens no carrinho (para o badge da bottom nav).
final cartCountProvider = Provider<int>(
  (ref) => ref.watch(cartControllerProvider).value?.totalItems ?? 0,
);
