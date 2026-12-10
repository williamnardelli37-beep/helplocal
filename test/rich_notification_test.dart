import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/theme/app_colors.dart';
import 'package:helplocal_app/features/push/data/rich_notification.dart';
import 'package:helplocal_app/features/push/domain/push_state.dart';

const _channel = AndroidNotificationChannel(
  'helplocal_default',
  'Notificações',
  importance: Importance.high,
);

Future<Uint8List> _png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = AppColors.orange,
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

PushMessage _message(Map<String, String> data) => PushMessage(
  title: 'Promoção relâmpago',
  body: 'Arroz 5 kg a R\$ 19,90 no Zaffari',
  data: {
    'notification_id': '9',
    'type': 'flash',
    'channel': 'default',
    ...data,
  },
);

Future<ui.Size> _sizeOf(Uint8List png) async {
  final image = (await (await ui.instantiateImageCodec(
    png,
  )).getNextFrame()).image;
  return ui.Size(image.width.toDouble(), image.height.toDouble());
}

void main() {
  testWidgets('imagem + mercado: foto grande, logótipo, ícone e cor do tipo', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final banner = await _png(2000, 1000);
      final logo = await _png(300, 300);
      final fetched = <String>[];
      final rich = RichNotification(
        fetch: (url) async {
          fetched.add(url);
          return url.endsWith('banner.png') ? banner : logo;
        },
      );

      final d = await rich.androidDetails(
        _message({
          'icon': 'clock',
          'color': 'orange',
          'image_url': 'https://cdn.test/banner.png',
          'market_name': 'Zaffari',
          'market_logo_url': 'https://cdn.test/zaffari.png',
        }),
        channel: _channel,
      );

      expect(fetched, hasLength(2));
      expect(d.icon, 'ic_stat_clock');
      // Laranja com contraste para o glifo branco do crachá.
      expect(d.color, AppColors.orangeStrong);
      expect(d.subText, 'Zaffari');
      expect(d.channelId, 'helplocal_default');
      final style = d.styleInformation as BigPictureStyleInformation;
      final picture = (style.bigPicture as ByteArrayAndroidBitmap).data;
      // Reduzida para no máximo 1024 de largura.
      expect((await _sizeOf(picture)).width, 1024);
      final large = (d.largeIcon! as ByteArrayAndroidBitmap).data;
      expect(await _sizeOf(large), const ui.Size(192, 192));
      // Imagem **e** logótipo: aberta, a notificação mantém o ícone grande
      // (o logótipo do mercado) ao lado da imagem.
      expect(style.hideExpandedLargeIcon, isFalse);
      expect(style.largeIcon, isNotNull);
    });
  });

  testWidgets('sem imagem nem mercado: texto + ícone do tipo num círculo', (
    tester,
  ) async {
    await tester.runAsync(() async {
      var calls = 0;
      final rich = RichNotification(
        fetch: (_) async {
          calls++;
          return null;
        },
      );
      final d = await rich.androidDetails(
        _message({'icon': 'gift', 'color': 'success'}),
        channel: _channel,
      );

      expect(calls, 0, reason: 'nada para descarregar');
      expect(d.icon, 'ic_stat_gift');
      expect(d.color, AppColors.success);
      expect(d.styleInformation, isA<BigTextStyleInformation>());
      expect(d.largeIcon, isA<ByteArrayAndroidBitmap>());
    });
  });

  testWidgets('imagem a falhar (timeout) ⇒ chega na mesma, sem imagem', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final rich = RichNotification(
        fetch: (_) => Completer<Uint8List?>().future, // nunca responde
        timeout: const Duration(milliseconds: 50),
      );
      final d = await rich.androidDetails(
        _message({'icon': 'tag', 'image_url': 'https://cdn.test/x.png'}),
        channel: _channel,
      );
      expect(d.styleInformation, isA<BigTextStyleInformation>());
      expect(d.largeIcon, isNotNull, reason: 'ícone do tipo como fallback');
    });
  });

  testWidgets('bytes que não são imagem e ficheiros > 1 MB são ignorados', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final huge = Uint8List(RichNotification.maxBytes + 1);
      final rich = RichNotification(
        fetch: (url) async =>
            url.contains('huge') ? huge : Uint8List.fromList([1, 2, 3]),
      );
      final d = await rich.androidDetails(
        _message({
          'icon': 'tag',
          'image_url': 'https://cdn.test/lixo.png',
          'market_logo_url': 'https://cdn.test/huge.png',
        }),
        channel: _channel,
      );
      expect(d.styleInformation, isA<BigTextStyleInformation>());
      expect(d.largeIcon, isNotNull);
    });
  });

  testWidgets('ícone e cor desconhecidos (app antiga) ⇒ marca e teal', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final d = await const RichNotification().androidDetails(
        _message({'icon': 'rocket', 'color': 'purple'}),
        channel: _channel,
      );
      expect(d.icon, 'ic_stat_notification');
      expect(d.color, AppColors.teal);
    });
  });

  test('fetchImage recusa URLs que não são http(s)', () async {
    expect(await fetchImage('file:///etc/passwd'), isNull);
    expect(await fetchImage('não é um url'), isNull);
  });

  testWidgets('logótipo largo (400×100) é recortado ao centro, não esticado', (
    tester,
  ) async {
    await tester.runAsync(() async {
      // Faixa verde de 100 px ao centro, vermelho dos lados.
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(const Rect.fromLTWH(0, 0, 400, 100),
          Paint()..color = const Color(0xFFFF0000));
      canvas.drawRect(const Rect.fromLTWH(150, 0, 100, 100),
          Paint()..color = const Color(0xFF00FF00));
      final wide = await recorder.endRecording().toImage(400, 100);
      final bytes = (await wide.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();

      final d = await RichNotification(fetch: (_) async => bytes)
          .androidDetails(
        _message({'market_logo_url': 'https://cdn.test/wide.png'}),
        channel: _channel,
      );
      final png = (d.largeIcon! as ByteArrayAndroidBitmap).data;
      final out = (await (await ui.instantiateImageCodec(png)).getNextFrame())
          .image;
      expect(out.width, out.height);
      final rgba = (await out.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      Color at(int x, int y) {
        final o = (y * out.width + x) * 4;
        return Color.fromARGB(rgba.getUint8(o + 3), rgba.getUint8(o),
            rgba.getUint8(o + 1), rgba.getUint8(o + 2));
      }

      // A meio da altura, perto das bordas do círculo: com o recorte certo
      // só se vê a faixa verde; esticado, ficava vermelho dos lados.
      final mid = out.height ~/ 2;
      for (final x in [12, out.width ~/ 2, out.width - 12]) {
        final c = at(x, mid);
        expect(c.g, greaterThan(0.8), reason: 'x=$x');
        expect(c.r, lessThan(0.2), reason: 'x=$x');
      }
    });
  });

  testWidgets('desenho que não acaba: ao fim do tecto sai a notificação '
      'simples (ícone e cor), nunca nenhuma', (tester) async {
    const rich = RichNotification(
      fetch: _never,
      timeout: Duration(minutes: 5), // a imagem sozinha não desistia
    );
    AndroidNotificationDetails? details;
    unawaited(rich
        .androidDetails(
          _message({
            'icon': 'gift',
            'color': 'success',
            'image_url': 'https://cdn.test/x.png',
            'market_name': 'Zaffari',
          }),
          channel: _channel,
        )
        .then((d) => details = d));

    await tester.pump(RichNotification.maxBuild - const Duration(seconds: 1));
    expect(details, isNull, reason: 'ainda a tentar');
    await tester.pump(const Duration(seconds: 2));
    expect(details, isNotNull);
    expect(details!.icon, 'ic_stat_gift');
    expect(details!.color, AppColors.success);
    expect(details!.subText, 'Zaffari');
    expect(details!.largeIcon, isNull);
    expect(details!.styleInformation, isA<BigTextStyleInformation>());

    // Deixa expirar a espera da imagem que ficou para trás.
    await tester.pump(const Duration(minutes: 6));
  });
}

Future<Uint8List?> _never(String url) => Completer<Uint8List?>().future;
