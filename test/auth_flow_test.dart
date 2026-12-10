import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

/// Testes de fluxo: simulam o percurso real do utilizador no login,
/// do primeiro toque até à home — sem precisar de dispositivo.
void main() {
  /// Submete e avança o tempo em passos fixos (o `pumpAndSettle` não
  /// serve nos caminhos de erro: o cursor do campo focado anima sempre).
  Future<void> submitAndWait(WidgetTester tester) async {
    await tester.tap(find.text('ENTRAR'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('login por email chega à home', (tester) async {
    await pumpTestApp(tester);

    await tester.enterText(
        find.byType(TextFormField).at(0), 'alisson@helplocal.com.br');
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.tap(find.text('ENTRAR'));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Alisson!'), findsOneWidget);
    expect(find.text("Sam's Club"), findsOneWidget);
  });

  testWidgets('login por telefone (com máscara) chega à home',
      (tester) async {
    await pumpTestApp(tester);

    await tester.enterText(find.byType(TextFormField).at(0), '54999110001');
    // A máscara aplica-se ao digitar dígitos.
    expect(find.text('(54) 99911-0001'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.tap(find.text('ENTRAR'));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Alisson!'), findsOneWidget);
  });

  testWidgets('senha errada mostra o erro e não navega', (tester) async {
    await pumpTestApp(tester);

    await tester.enterText(
        find.byType(TextFormField).at(0), 'alisson@helplocal.com.br');
    await tester.enterText(find.byType(TextFormField).at(1), 'senha-errada');
    await submitAndWait(tester);

    expect(find.text('Email/telefone ou senha incorretos'), findsOneWidget);
    expect(find.text('Bem-vindo de volta'), findsOneWidget);
  });

  testWidgets('email sem conta na base também é recusado', (tester) async {
    await pumpTestApp(tester);

    await tester.enterText(
        find.byType(TextFormField).at(0), 'ninguem@helplocal.com.br');
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await submitAndWait(tester);

    expect(find.text('Email/telefone ou senha incorretos'), findsOneWidget);
  });

  testWidgets('identificador inválido nem submete', (tester) async {
    await pumpTestApp(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'alisson');
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await submitAndWait(tester);

    expect(find.text('Email ou telefone inválido'), findsOneWidget);
    expect(find.text('Bem-vindo de volta'), findsOneWidget);
  });

  testWidgets('recuperar acesso: OTP 123456 leva à nova senha',
      (tester) async {
    await pumpTestApp(tester);

    await tester.tap(find.text('Esqueci a senha'));
    await tester.pumpAndSettle();
    expect(find.text('Recuperar acesso'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '035.169.470-63');
    await tester.tap(find.text('ENVIAR CÓDIGO'));
    await tester.pumpAndSettle();
    expect(find.text('Código de verificação'), findsOneWidget);
    // Cooldown de 30 s no reenvio.
    expect(find.textContaining('Reenviar em'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('VERIFICAR'));
    await tester.pumpAndSettle();
    expect(find.text('Nova senha'), findsWidgets);

    await tester.enterText(find.byType(TextFormField).at(0), 'novasenha8');
    await tester.enterText(find.byType(TextFormField).at(1), 'novasenha8');
    await tester.tap(find.text('GUARDAR SENHA'));
    await tester.pumpAndSettle();
    expect(find.text('Bem-vindo de volta'), findsOneWidget);
  });
}
