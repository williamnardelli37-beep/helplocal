import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

void main() {
  testWidgets('sem sessão, o app arranca no ecrã de login', (tester) async {
    await pumpTestApp(tester);

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(find.text('ENTRAR'), findsOneWidget);
  });

  testWidgets('com sessão persistida, o app restaura para a home',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    expect(find.text('Olá, Alisson!'), findsOneWidget);
    // Bottom nav da shell autenticada.
    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Compras'), findsOneWidget);
    // Mercados próximos ordenados por distância — o Sam's Club é o mais
    // perto do endereço do Alisson no db.json.
    expect(find.text("Sam's Club"), findsOneWidget);
  });
}
