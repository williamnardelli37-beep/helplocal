import '../../features/markets/domain/market.dart';
import '../../l10n/generated/app_localizations.dart';

/// `hours` normalizados → `Seg–Sáb 08:00–22:00 · Dom 08:30–20:00`.
/// Dias ausentes = fechado (omitidos); dias consecutivos com o mesmo
/// horário agrupam-se. Ordem: segunda…sábado, domingo.
String formatOpeningHours(List<OpeningHours> hours, AppLocalizations l10n) {
  if (hours.isEmpty) return '';
  final names = [
    l10n.daySun, l10n.dayMon, l10n.dayTue, l10n.dayWed,
    l10n.dayThu, l10n.dayFri, l10n.daySat,
  ];
  const order = [1, 2, 3, 4, 5, 6, 0];
  final byDay = {for (final h in hours) h.day: h};

  final parts = <String>[];
  var i = 0;
  while (i < order.length) {
    final first = byDay[order[i]];
    if (first == null) {
      i++;
      continue;
    }
    var j = i;
    while (j + 1 < order.length &&
        byDay[order[j + 1]]?.range == first.range) {
      j++;
    }
    final label = i == j
        ? names[order[i]]
        : '${names[order[i]]}–${names[order[j]]}';
    parts.add('$label ${first.range}');
    i = j + 1;
  }
  return parts.join(' · ');
}
