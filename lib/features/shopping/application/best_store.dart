/// Decide onde compensa fechar a lista. Dart puro, sem Flutter.
typedef Wanted = ({String name, int quantity});
typedef Offer = ({String store, String title, int cents, String image});
typedef StoreTotal = ({
  String store,
  int cents,
  List<String> missing,
  List<Offer?> picks,
});

String fold(String s) {
  var out = s.toLowerCase();
  const from = 'áàâãäéêëíïóôõöúüç', to = 'aaaaaeeeiioooouuc';
  for (var i = 0; i < from.length; i++) {
    out = out.replaceAll(from[i], to[i]);
  }
  return out;
}

final _size = RegExp(r'(\d+(?:[.,]\d+)?)\s*(kg|g|ml|litros?|lt|l)\b');

/// Tamanho em g ou ml, para não comparar 1 kg com 5 kg.
String? sizeOf(String name) {
  final m = _size.firstMatch(fold(name));
  if (m == null) return null;
  final unit = m[2]!;
  final big = unit == 'kg' || unit.startsWith('l');
  final value = double.parse(m[1]!.replaceAll(',', '.')) * (big ? 1000 : 1);
  return '${value.round()}${unit == 'kg' || unit == 'g' ? 'g' : 'ml'}';
}

List<String> words(String name) => fold(name)
    .replaceAll(_size, ' ')
    .split(RegExp(r'[^a-z0-9]+'))
    .where((w) => w.length > 1 && !const {'de', 'da', 'do', 'em', 'com', 'para'}.contains(w))
    .toList();

bool matches(String wanted, String title) {
  if (sizeOf(wanted) != sizeOf(title)) return false;
  final need = words(wanted);
  if (need.isEmpty) return false;
  final have = words(title).toSet();
  // O tipo do produto (1ª palavra) tem de bater, além de 60% do nome.
  return have.contains(need.first) &&
      need.where(have.contains).length / need.length >= 0.6;
}

/// Lê uma lista digitada ou colada: um item por linha ("2x leite 1L").
List<Wanted> parseList(String text) => [
      for (final raw in text.split(RegExp(r'[\n;]')))
        if (_line(raw) case final item?) item,
    ];

Wanted? _line(String raw) {
  var name = raw.replaceFirst(RegExp(r'^\s*(?:[-*•]|\d+[.)](?=\s))\s*'), '').trim();
  var quantity = 1;
  final m = RegExp(r'^(\d{1,2})(?:\s*[xX]\s+|\s+(?!(?:kg|g|ml|l|litros?)\b))')
      .firstMatch(name);
  if (m != null) {
    quantity = int.parse(m[1]!);
    name = name.substring(m.end).trim();
  }
  return name.isEmpty || quantity < 1 ? null : (name: name, quantity: quantity);
}

/// Ofertas compatíveis. Sem tamanho pedido, usa o mais comum em todos.
List<Offer> candidates(String wanted, List<Offer> offers) {
  final size = sizeOf(wanted);
  if (size != null) return [for (final o in offers) if (matches(wanted, o.title)) o];
  final need = words(wanted);
  final found = [
    for (final o in offers)
      if (need.isNotEmpty &&
          words(o.title).contains(need.first) &&
          need.where(words(o.title).contains).length / need.length >= 0.6)
        o,
  ];
  final stores = <String?, Set<String>>{};
  for (final o in found) {
    stores.putIfAbsent(sizeOf(o.title), () => {}).add(o.store);
  }
  if (stores.isEmpty) return found;
  final common = stores.entries
      .reduce((a, b) => b.value.length > a.value.length ? b : a)
      .key;
  return [for (final o in found) if (sizeOf(o.title) == common) o];
}

/// Mais completos primeiro; entre eles, o mais barato.
/// [choices] guarda a troca feita pelo usuário: chave "mercado|item".
List<StoreTotal> rankStores(List<Wanted> list, List<List<Offer>> offers,
    [Map<String, Offer> choices = const {}]) {
  final stores = {for (final group in offers) ...group.map((o) => o.store)};
  final valid = [
    for (var i = 0; i < list.length; i++) candidates(list[i].name, offers[i]),
  ];
  final result = <StoreTotal>[];
  for (final store in stores) {
    var total = 0;
    final missing = <String>[];
    final picks = <Offer?>[];
    for (var i = 0; i < list.length; i++) {
      final own = [
        for (final o in valid[i])
          if (o.store == store && o.cents > 0) o,
      ]..sort((a, b) => a.cents.compareTo(b.cents));
      final pick = choices['$store|$i'] ?? (own.isEmpty ? null : own.first);
      picks.add(pick);
      if (pick == null) {
        missing.add(list[i].name);
      } else {
        total += pick.cents * list[i].quantity;
      }
    }
    if (missing.length < list.length) {
      result.add((store: store, cents: total, missing: missing, picks: picks));
    }
  }
  result.sort((a, b) {
    final byMissing = a.missing.length.compareTo(b.missing.length);
    return byMissing != 0 ? byMissing : a.cents.compareTo(b.cents);
  });
  return result;
}

/// Total comprando cada item onde é mais barato; null se faltar algum.
int? splitTotal(List<Wanted> list, List<StoreTotal> ranked) {
  var total = 0;
  for (var i = 0; i < list.length; i++) {
    final prices = [
      for (final s in ranked)
        if (s.picks[i] case final pick?) pick.cents,
    ]..sort();
    if (prices.isEmpty) return null;
    total += prices.first * list[i].quantity;
  }
  return total;
}
