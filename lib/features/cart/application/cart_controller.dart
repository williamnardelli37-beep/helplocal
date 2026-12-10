import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/application/auth_controller.dart';
import '../../catalog/domain/product.dart';
import '../../compare/domain/comparison.dart';
import '../data/cart_repository.dart';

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
          if (selected.contains(i.productId))
            CompareItem(productId: i.productId, quantity: i.quantity),
      ];

  bool get allSelected =>
      items.isNotEmpty && selected.length == items.length;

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
/// (o servidor ganha). No 1.º login com carrinho local não vazio e servidor
/// vazio, migra com `PUT /cart`. Mutações aplicam-se localmente, persistem
/// e vão ao servidor; se falharem, o snapshot anterior volta.
///
/// A cache é **por utilizador** (`cart.items.<id>`): sem sessão o estado é
/// vazio e outra conta no mesmo telemóvel nunca vê (nem migra) o carrinho
/// da anterior.
class CartController extends AsyncNotifier<CartState> {
  static const kItemsPrefix = 'cart.items';
  static const kSelectedPrefix = 'cart.selected';
  static const debounce = Duration(milliseconds: 300);

  static String itemsKey(int userId) => '$kItemsPrefix.$userId';
  static String selectedKey(int userId) => '$kSelectedPrefix.$userId';

  final _debounces = <int, Timer>{};
  int? _userId;

  @override
  Future<CartState> build() async {
    ref.onDispose(_cancelDebounces);
    // Sessão nova/terminada ⇒ carrinho recomeça (rebuild por `select`).
    _userId = ref.watch(authControllerProvider.select((a) => a.value?.user.id));
    final userId = _userId;
    if (userId == null) return const CartState();
    final cached = await _readCache(userId);
    unawaited(_reconcile(cached));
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
      final selected =
          prefs.getStringList(selectedKey(userId))?.map(int.parse).toSet() ??
              {for (final i in items) i.productId};
      return CartState(
        items: items,
        selected: selected.where((id) => items.any((i) => i.productId == id)).toSet(),
      );
    } catch (_) {
      return const CartState();
    }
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
  Future<void> _applyServer(Cart cart) async {
    final local = _current;
    final ids = {for (final i in cart.items) i.productId};
    final selected = local.items.isEmpty
        ? ids
        : {
            ...local.selected.where(ids.contains),
            ...ids.where((id) => local.item(id) == null),
          };
    await _persist(CartState(items: cart.items, selected: selected));
  }

  Future<void> _reconcile(CartState cached) async {
    try {
      final server = await _repo.get();
      if (server.isEmpty && cached.items.isNotEmpty) {
        // 1.º login com carrinho local: migra para o servidor.
        await _applyServer(await _repo.replace(_asItems(cached)));
      } else {
        await _applyServer(server);
      }
    } catch (_) {
      // Sem rede: fica com a cache.
    }
  }

  static List<CompareItem> _asItems(CartState s) => [
        for (final i in s.items)
          CompareItem(productId: i.productId, quantity: i.quantity),
      ];

  Future<void> _write(CartState next, Future<void> Function() call) async {
    final snapshot = _current;
    await _persist(next);
    try {
      await call();
    } catch (_) {
      await _persist(snapshot);
      ref.read(cartSyncErrorProvider.notifier).bump();
    }
  }

  /// Adiciona quantidade; itens novos entram seleccionados.
  Future<void> add(Product product, int quantity) async {
    final s = _current;
    final existing = s.item(product.id);
    final qty = (existing?.quantity ?? 0) + quantity;
    final items = existing == null
        ? [...s.items, CartItem(product: product, quantity: qty)]
        : [
            for (final i in s.items)
              i.productId == product.id ? i.copyWith(quantity: qty) : i,
          ];
    await _write(
      CartState(items: items, selected: {...s.selected, product.id}),
      () => _repo.putItem(product.id, qty),
    );
  }

  /// Stepper: aplica já, envia ao servidor com debounce de 300 ms.
  Future<void> setQuantity(int productId, int quantity) async {
    if (quantity < 1 || quantity > 99) return;
    final s = _current;
    if (s.item(productId) == null) return;
    final snapshot = s;
    await _persist(s.copyWith(items: [
      for (final i in s.items)
        i.productId == productId ? i.copyWith(quantity: quantity) : i,
    ]));
    _debounces[productId]?.cancel();
    _debounces[productId] = Timer(debounce, () async {
      _debounces.remove(productId);
      try {
        await _repo.putItem(productId, quantity);
      } catch (_) {
        await _persist(snapshot);
        ref.read(cartSyncErrorProvider.notifier).bump();
      }
    });
  }

  Future<void> remove(int productId) async {
    // Um PUT atrasado do stepper ressuscitaria o item apagado.
    _debounces.remove(productId)?.cancel();
    final s = _current;
    await _write(
      CartState(
        items: [for (final i in s.items) if (i.productId != productId) i],
        selected: {...s.selected}..remove(productId),
      ),
      () => _repo.removeItem(productId),
    );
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
        selected: value ? {for (final i in s.items) i.productId} : const {}));
  }

  Future<void> clear() {
    _cancelDebounces();
    return _write(const CartState(), _repo.clear);
  }
}

final cartControllerProvider =
    AsyncNotifierProvider<CartController, CartState>(CartController.new);

/// Total de itens no carrinho (para o badge da bottom nav).
final cartCountProvider = Provider<int>(
  (ref) => ref.watch(cartControllerProvider).value?.totalItems ?? 0,
);
