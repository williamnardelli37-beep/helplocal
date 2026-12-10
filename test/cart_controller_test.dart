import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/network/api_exception.dart';
import 'package:helplocal_app/features/auth/application/auth_controller.dart';
import 'package:helplocal_app/features/auth/data/auth_repository.dart';
import 'package:helplocal_app/features/cart/application/cart_controller.dart';
import 'package:helplocal_app/features/cart/data/cart_repository.dart';
import 'package:helplocal_app/features/catalog/domain/product.dart';
import 'package:helplocal_app/features/compare/domain/comparison.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repositório falso: guarda o "servidor" em memória e regista chamadas.
class _FakeCartRepository implements CartRepository {
  _FakeCartRepository({Map<int, int>? server}) : server = server ?? {};

  final Map<int, int> server;
  bool failWrites = false;
  final calls = <String>[];

  static Product product(int id) => Product(id: id, name: 'P$id');

  Cart get _cart => Cart(items: [
        for (final e in server.entries)
          CartItem(product: product(e.key), quantity: e.value),
      ]);

  void _guard() {
    if (failWrites) {
      throw const ApiException(statusCode: 500, message: 'boom');
    }
  }

  @override
  Future<Cart> get() async {
    calls.add('get');
    return _cart;
  }

  @override
  Future<Cart> replace(List<CompareItem> items) async {
    calls.add('replace');
    _guard();
    server
      ..clear()
      ..addEntries([for (final i in items) MapEntry(i.productId, i.quantity)]);
    return _cart;
  }

  @override
  Future<Cart> putItem(int productId, int quantity) async {
    calls.add('put:$productId:$quantity');
    _guard();
    server[productId] = quantity;
    return _cart;
  }

  @override
  Future<void> removeItem(int productId) async {
    calls.add('remove:$productId');
    _guard();
    server.remove(productId);
  }

  @override
  Future<void> clear() async {
    calls.add('clear');
    _guard();
    server.clear();
  }

  @override
  Future<Comparison> totals({LatLng? origin}) => throw UnimplementedError();
}

/// Sessão fixa para um utilizador (sem storage nem rede).
class _FakeAuth extends AuthController {
  _FakeAuth(this.userId);

  final int? userId;

  @override
  Future<AuthSession?> build() async {
    final id = userId;
    if (id == null) return null;
    return AuthSession(
      tokens: AuthTokens(
        accessToken: 'a',
        accessExpiresAt: DateTime(2099),
        refreshToken: 'r',
        refreshExpiresAt: DateTime(2099),
      ),
      user: User(
        id: id,
        name: 'U$id',
        email: 'u$id@x.co',
        phone: '',
        cpf: '',
        address: const Address(),
      ),
    );
  }
}

ProviderContainer _container(_FakeCartRepository repo, {int? userId = 1}) {
  final container = ProviderContainer(overrides: [
    cartRepositoryProvider.overrideWithValue(repo),
    authControllerProvider.overrideWith(() => _FakeAuth(userId)),
  ]);
  addTearDown(container.dispose);
  return container;
}

String _itemsJson(int id, int qty) =>
    '[{"product":{"id":$id,"name":"P$id"},"quantity":$qty}]';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 10));

/// Mantém o provider vivo, espera pela sessão, pelo cache e pela
/// reconciliação, e devolve o estado.
Future<CartState> _ready(ProviderContainer c) async {
  c.listen(cartControllerProvider, (_, _) {});
  await c.read(authControllerProvider.future);
  await _settle();
  await _settle();
  return c.read(cartControllerProvider).value!;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('adicionar é optimista e chama PUT /cart/items/{id}', () async {
    final repo = _FakeCartRepository();
    final c = _container(repo);
    await _ready(c);

    await c
        .read(cartControllerProvider.notifier)
        .add(_FakeCartRepository.product(12), 2);

    final state = c.read(cartControllerProvider).value!;
    expect(state.item(12)?.quantity, 2);
    expect(state.selected, {12});
    expect(repo.calls, contains('put:12:2'));
    expect(repo.server, {12: 2});
  });

  test('escrita falhada repõe o snapshot e sinaliza o erro', () async {
    final repo = _FakeCartRepository(server: {12: 1});
    final c = _container(repo);
    await _ready(c);
    expect(c.read(cartControllerProvider).value!.item(12)?.quantity, 1);

    repo.failWrites = true;
    await c.read(cartControllerProvider.notifier).remove(12);

    expect(c.read(cartControllerProvider).value!.item(12)?.quantity, 1);
    expect(c.read(cartSyncErrorProvider), 1);
  });

  test('carrinho local não vazio com servidor vazio migra com PUT /cart',
      () async {
    // Cache local de uma sessão anterior.
    SharedPreferences.setMockInitialValues({
      CartController.itemsKey(1): _itemsJson(12, 3),
    });
    final repo = _FakeCartRepository();
    final c = _container(repo);
    final cached = await _ready(c);
    expect(cached.item(12)?.quantity, 3);

    expect(repo.calls, ['get', 'replace']);
    expect(repo.server, {12: 3});
  });

  test('a cache é por utilizador: outra conta não vê nem migra o carrinho',
      () async {
    // Carrinho local do utilizador 1 (e chave antiga sem utilizador).
    SharedPreferences.setMockInitialValues({
      CartController.itemsKey(1): _itemsJson(12, 3),
      CartController.kItemsPrefix: _itemsJson(99, 1),
    });
    final repo = _FakeCartRepository();
    final c = _container(repo, userId: 2);
    final state = await _ready(c);

    expect(state.items, isEmpty);
    // Servidor vazio + cache vazia ⇒ sem migração do carrinho alheio.
    expect(repo.calls, ['get']);
    expect(repo.server, isEmpty);
    // A chave antiga sem utilizador foi descartada.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(CartController.kItemsPrefix), isNull);
    expect(prefs.getString(CartController.itemsKey(1)), isNotNull);
  });

  test('sem sessão o carrinho é vazio e não toca no servidor', () async {
    SharedPreferences.setMockInitialValues({
      CartController.itemsKey(1): _itemsJson(12, 3),
    });
    final repo = _FakeCartRepository(server: {12: 3});
    final c = _container(repo, userId: null);
    final state = await _ready(c);
    expect(state.items, isEmpty);
    expect(repo.calls, isEmpty);
  });

  test('remover cancela um PUT atrasado do stepper', () async {
    final repo = _FakeCartRepository(server: {12: 1});
    final c = _container(repo);
    await _ready(c);

    final notifier = c.read(cartControllerProvider.notifier);
    await notifier.setQuantity(12, 5);
    await notifier.remove(12);
    await Future<void>.delayed(CartController.debounce * 2);

    expect(repo.calls.where((s) => s.startsWith('put')), isEmpty);
    expect(repo.server, isEmpty);
  });

  test('servidor ganha na reconciliação', () async {
    SharedPreferences.setMockInitialValues({
      CartController.itemsKey(1): _itemsJson(12, 3),
    });
    final repo = _FakeCartRepository(server: {15: 1});
    final c = _container(repo);
    await _ready(c);

    final state = c.read(cartControllerProvider).value!;
    expect(state.item(12), isNull);
    expect(state.item(15)?.quantity, 1);
    expect(repo.calls, ['get']);
  });

  test('stepper envia ao servidor com debounce', () async {
    final repo = _FakeCartRepository(server: {12: 1});
    final c = _container(repo);
    await _ready(c);

    final notifier = c.read(cartControllerProvider.notifier);
    await notifier.setQuantity(12, 2);
    await notifier.setQuantity(12, 3);
    expect(c.read(cartControllerProvider).value!.item(12)?.quantity, 3);
    expect(repo.calls.where((s) => s.startsWith('put')), isEmpty);

    await Future<void>.delayed(CartController.debounce * 2);
    expect(repo.calls.where((s) => s.startsWith('put')), ['put:12:3']);
  });
}
