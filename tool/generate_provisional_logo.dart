// Gera o logótipo PROVISÓRIO da app (fundo teal + carrinho branco do
// BrandLogo) até o PO entregar os ficheiros definitivos.
//
//   flutter test tool/generate_provisional_logo.dart
//   dart run flutter_launcher_icons
//
// Escreve em assets/logo/: app_icon.png (1024×1024, sem transparência) e
// app_icon_foreground.png (camada da frente do ícone adaptativo Android).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _teal = Color(0xFF0FA3A8);
const _size = 1024;

Future<void> _write(String path, {required bool background, required double glyph}) async {
  final recorder = ui.PictureRecorder();
  final rect = Rect.fromLTWH(0, 0, _size.toDouble(), _size.toDouble());
  final canvas = Canvas(recorder, rect);
  if (background) canvas.drawRect(rect, Paint()..color = _teal);
  final icon = Icons.shopping_cart_rounded;
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(fontFamily: icon.fontFamily, fontSize: _size * glyph, color: Colors.white),
    ),
  )..layout();
  painter.paint(canvas, rect.center - Offset(painter.width / 2, painter.height / 2));
  final image = await recorder.endRecording().toImage(_size, _size);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  testWidgets('gera o logótipo provisório', (tester) async {
    await tester.runAsync(() async {
      final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
      final font = File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())))).load();
      // O ícone adaptativo corta ~1/3 das margens: o carrinho da frente é mais pequeno.
      await _write('assets/logo/app_icon.png', background: true, glyph: 0.62);
      await _write('assets/logo/app_icon_foreground.png', background: false, glyph: 0.42);
    });
  });
}
