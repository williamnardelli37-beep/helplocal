// Dinheiro no fio é string `"4.89"` (BRL, 2 casas). Localmente somamos em
// **centavos inteiros** — nunca `double` puro.

/// `"4.89"` → `489`. Aceita `"4,89"`, `"4"`, `null` (→ 0) e números.
int moneyToCents(Object? money) {
  if (money == null) return 0;
  if (money is int) return money * 100;
  if (money is double) return (money * 100).round();
  final text = money.toString().trim().replaceAll(',', '.');
  if (text.isEmpty) return 0;
  final negative = text.startsWith('-');
  final parts = text.replaceFirst('-', '').split('.');
  final units = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
  var fraction = parts.length > 1 ? parts[1] : '';
  fraction = '${fraction}00'.substring(0, 2);
  final cents = units * 100 + (int.tryParse(fraction) ?? 0);
  return negative ? -cents : cents;
}

/// `489` → `"4.89"` (formato canónico da API).
String centsToMoney(int cents) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs();
  return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
}

/// `489` → `R$ 4,89`; `123456` → `R$ 1.234,56` (ponto nos milhares).
String formatCents(int cents) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs();
  final units = (abs ~/ 100).toString();
  final grouped = StringBuffer();
  for (var i = 0; i < units.length; i++) {
    if (i > 0 && (units.length - i) % 3 == 0) grouped.write('.');
    grouped.write(units[i]);
  }
  return '${sign}R\$ $grouped,${(abs % 100).toString().padLeft(2, '0')}';
}

/// `"4.89"` → `R$ 4,89`.
String formatMoney(Object? money) => formatCents(moneyToCents(money));
