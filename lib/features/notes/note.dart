/// Nota de compras. Dart puro, para salvar em JSON.
class NoteItem {
  const NoteItem(this.name, this.quantity, this.cents, {this.done = false});

  factory NoteItem.fromJson(Map<String, dynamic> j) => NoteItem(
        j['name'] as String,
        j['quantity'] as int,
        j['cents'] as int?,
        done: j['done'] == true,
      );

  final String name;
  final int quantity;

  /// Preço unitário; null quando o mercado não tinha o item no catálogo.
  final int? cents;
  final bool done;

  NoteItem toggled() => NoteItem(name, quantity, cents, done: !done);

  Map<String, dynamic> toJson() =>
      {'name': name, 'quantity': quantity, 'cents': cents, 'done': done};
}

class Note {
  const Note({required this.id, required this.store, required this.items});

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: j['id'] as int,
        store: j['store'] as String,
        items: [
          for (final i in j['items'] as List)
            NoteItem.fromJson(i as Map<String, dynamic>),
        ],
      );

  /// Momento da criação em milissegundos.
  final int id;
  final String store;
  final List<NoteItem> items;

  int get total =>
      items.fold(0, (sum, i) => sum + (i.cents ?? 0) * i.quantity);

  String get date {
    final d = DateTime.fromMillisecondsSinceEpoch(id);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  static String money(int cents) =>
      'R\$ ${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';

  String get text => [
        'Lista de compras: $store ($date)',
        for (final i in items)
          '- ${i.quantity}x ${i.name}${i.cents == null ? ' (sem preço)' : ' · ${money(i.cents!)}'}',
        'Total estimado: ${money(total)}',
      ].join('\n');

  Map<String, dynamic> toJson() => {
        'id': id,
        'store': store,
        'items': [for (final i in items) i.toJson()],
      };
}
