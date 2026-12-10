import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/utils/hours.dart';
import 'package:helplocal_app/features/markets/domain/market.dart';
import 'package:helplocal_app/l10n/generated/app_localizations.dart';

Future<AppLocalizations> _l10n(WidgetTester tester) async {
  late AppLocalizations l10n;
  await tester.pumpWidget(MaterialApp(
    locale: const Locale('pt'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(builder: (context) {
      l10n = AppLocalizations.of(context);
      return const SizedBox();
    }),
  ));
  return l10n;
}

OpeningHours _h(int day, String opens, String closes) =>
    OpeningHours(day: day, opensAt: opens, closesAt: closes);

void main() {
  testWidgets('agrupa dias consecutivos com o mesmo horário',
      (tester) async {
    final l10n = await _l10n(tester);
    final hours = [
      for (var d = 1; d <= 6; d++) _h(d, '08:00', '22:00'),
      _h(0, '08:30', '20:00'),
    ];
    expect(formatOpeningHours(hours, l10n),
        'Seg–Sáb 08:00–22:00 · Dom 08:30–20:00');
  });

  testWidgets('dias ausentes são omitidos e sábado pode ser diferente',
      (tester) async {
    final l10n = await _l10n(tester);
    final hours = [
      for (var d = 1; d <= 5; d++) _h(d, '08:00', '18:00'),
      _h(6, '08:00', '12:00'),
    ];
    expect(formatOpeningHours(hours, l10n),
        'Seg–Sex 08:00–18:00 · Sáb 08:00–12:00');
  });

  testWidgets('sem horários devolve vazio', (tester) async {
    final l10n = await _l10n(tester);
    expect(formatOpeningHours(const [], l10n), '');
  });
}
