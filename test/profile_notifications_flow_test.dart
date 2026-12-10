import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('notificações: lista semeada, badge e limpar tudo',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    // Badge das 5 notificações semeadas.
    expect(find.text('5'), findsWidgets);

    await _tapTab(tester, 'Notificações');
    expect(
        find.textContaining('Novos estabelecimentos'), findsOneWidget);
    expect(find.text('Limpar notificações (5)'), findsOneWidget);

    await tester.tap(find.text('Limpar notificações (5)'));
    await tester.pumpAndSettle();

    expect(find.text('Não há notificações por aqui!'), findsOneWidget);

    // Persistência: reiniciar mantém tudo apagado.
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpTestApp(tester, prefs: null);
    await _tapTab(tester, 'Notificações');
    expect(find.text('Não há notificações por aqui!'), findsOneWidget);
  });

  testWidgets('permissões de notificações persistem os toggles',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await _tapTab(tester, 'Notificações');
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Permissões de notificações'), findsOneWidget);
    // Contrato: sem linha no servidor os 5 toggles começam ON — desliga um.
    final tile = find.widgetWithText(SwitchListTile, 'Informativo HelpLocal');
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);

    // Reinicia e confirma que ficou OFF (persistido no "servidor").
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpTestApp(tester, prefs: null);
    await _tapTab(tester, 'Notificações');
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Informativo HelpLocal'))
          .value,
      isFalse,
    );
  });

  testWidgets('perfil: dados do utilizador e meus dados', (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    // Avatar da home (círculo com inicial A) → perfil.
    await tester.tap(find.text('A').first);
    await tester.pumpAndSettle();

    expect(find.text('Alisson Agostinetto'), findsOneWidget);
    expect(find.text('035.169.470-63'), findsOneWidget);

    await tester.tap(find.text('Meus dados'));
    await tester.pumpAndSettle();
    expect(find.text('alisson@helplocal.com.br'), findsOneWidget);
  });

  testWidgets('trocar idioma para English muda o app e persiste',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await tester.tap(find.text('A').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Idioma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    // O menu re-renderiza em inglês.
    expect(find.text('Language'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sign out'), findsOneWidget);

    // Sair com confirmação → login em inglês.
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });
}
