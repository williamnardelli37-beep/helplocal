import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../notifications/domain/notification_catalog.dart';
import '../domain/push_state.dart';

/// Descarrega uma imagem para a notificação. `null` = segue sem ela.
typedef ImageFetcher = Future<Uint8List?> Function(String url);

/// Desenho da notificação Android a partir do `data` do push (contrato
/// v1.6): ícone e cor do tipo, logótipo do mercado (ou o ícone do tipo num
/// círculo da cor dele) e a imagem da campanha em grande.
///
/// Corre também no isolate de segundo plano do FCM: nada de Riverpod nem
/// de estado da UI aqui.
class RichNotification {
  const RichNotification({
    this.fetch = fetchImage,
    this.timeout = maxWait,
    this.buildTimeout = maxBuild,
  });

  final ImageFetcher fetch;

  /// Tempo máximo por imagem; depois disso segue sem ela.
  final Duration timeout;

  /// Tecto para o desenho todo (descargas + bitmaps). Passado isto sai a
  /// notificação simples: com a app fechada, mais vale uma notificação
  /// sem imagem do que nenhuma.
  final Duration buildTimeout;

  static const maxBuild = Duration(seconds: 8);

  /// Limites do § M-1: 5 s e 1 MB por imagem.
  static const maxWait = Duration(seconds: 5);
  static const maxBytes = 1024 * 1024;

  /// A imagem grande é reduzida antes de ir para o sistema (o Android
  /// recusa notificações com bitmaps muito grandes).
  static const _pictureMaxWidth = 1024;
  static const _largeIconSize = 192;

  Future<AndroidNotificationDetails> androidDetails(
    PushMessage message, {
    required AndroidNotificationChannel channel,
  }) async {
    try {
      return await _rich(message, channel: channel).timeout(buildTimeout);
    } catch (_) {
      // Demorou de mais ou o desenho falhou.
      return simpleDetails(message, channel: channel);
    }
  }

  /// Só texto, ícone e cor do tipo: nada para descarregar nem desenhar.
  static AndroidNotificationDetails simpleDetails(
    PushMessage message, {
    required AndroidNotificationChannel channel,
  }) {
    final data = message.data;
    return AndroidNotificationDetails(
      channel.id,
      channel.name,
      channelDescription: channel.description,
      importance: channel.importance,
      priority: channel.playSound ? Priority.high : Priority.defaultPriority,
      playSound: channel.playSound,
      enableVibration: channel.enableVibration,
      icon: NotificationCatalog.drawable(data['icon'] ?? ''),
      color: NotificationCatalog.color(data['color'] ?? ''),
      subText: data['market_name'],
      styleInformation: BigTextStyleInformation(message.body ?? ''),
    );
  }

  Future<AndroidNotificationDetails> _rich(
    PushMessage message, {
    required AndroidNotificationChannel channel,
  }) async {
    final data = message.data;
    final iconKey = data['icon'] ?? '';
    final color = NotificationCatalog.color(data['color'] ?? '');

    final imageUrl = data['image_url'];
    final logoUrl = data['market_logo_url'];
    final downloads = await Future.wait([
      imageUrl == null ? Future.value() : _safeFetch(imageUrl),
      logoUrl == null ? Future.value() : _safeFetch(logoUrl),
    ]);

    final picture = await _resize(downloads[0], _pictureMaxWidth);
    final logo = await _circle(downloads[1]);
    final largeIcon = logo ??
        await _typeBadge(NotificationCatalog.icon(iconKey), color);

    final largeBitmap =
        largeIcon == null ? null : ByteArrayAndroidBitmap(largeIcon);
    return AndroidNotificationDetails(
      channel.id,
      channel.name,
      channelDescription: channel.description,
      importance: channel.importance,
      priority: channel.playSound ? Priority.high : Priority.defaultPriority,
      playSound: channel.playSound,
      enableVibration: channel.enableVibration,
      icon: NotificationCatalog.drawable(iconKey),
      color: color,
      largeIcon: largeBitmap,
      subText: data['market_name'],
      styleInformation: picture == null
          ? BigTextStyleInformation(message.body ?? '')
          : BigPictureStyleInformation(
              ByteArrayAndroidBitmap(picture),
              largeIcon: largeBitmap,
              summaryText: message.body,
              // Fechada: miniatura da imagem à direita. Expandida: a imagem
              // a toda a largura **e** o ícone grande (logótipo do mercado)
              // — a decisão do PO é imagem e logótipo, não um ou outro.
              showBigPictureWhenCollapsed: true,
              hideExpandedLargeIcon: false,
            ),
    );
  }

  Future<Uint8List?> _safeFetch(String url) async {
    try {
      final bytes = await fetch(url).timeout(timeout);
      return bytes == null || bytes.length > maxBytes ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  /// Valida que é uma imagem e reduz-a; bytes inválidos ⇒ `null`.
  static Future<Uint8List?> _resize(Uint8List? bytes, int maxWidth) async {
    if (bytes == null) return null;
    try {
      final descriptor = await ui.ImageDescriptor.encoded(
          await ui.ImmutableBuffer.fromUint8List(bytes));
      // Só reduz: uma imagem pequena não é ampliada.
      final codec = await descriptor.instantiateCodec(
          targetWidth: descriptor.width > maxWidth ? maxWidth : null);
      final image = (await codec.getNextFrame()).image;
      descriptor.dispose();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return png?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  /// Logótipo recortado em círculo.
  static Future<Uint8List?> _circle(Uint8List? bytes) async {
    if (bytes == null) return null;
    try {
      const size = _largeIconSize;
      // Só o lado menor é fixado: a proporção mantém-se e é o `cover` que
      // recorta. Fixar os dois lados esticava um logótipo largo.
      final descriptor = await ui.ImageDescriptor.encoded(
          await ui.ImmutableBuffer.fromUint8List(bytes));
      final wide = descriptor.width >= descriptor.height;
      final shortSide = wide ? descriptor.height : descriptor.width;
      final target = shortSide > size ? size : null;
      final codec = await descriptor.instantiateCodec(
        targetWidth: wide ? null : target,
        targetHeight: wide ? target : null,
      );
      final image = (await codec.getNextFrame()).image;
      descriptor.dispose();
      final png = await _paint(size, (canvas, rect) {
        canvas.clipPath(Path()..addOval(rect));
        canvas.drawRect(rect, Paint()..color = Colors.white);
        paintImage(canvas: canvas, rect: rect, image: image, fit: BoxFit.cover);
      });
      image.dispose();
      return png;
    } catch (_) {
      return null;
    }
  }

  /// Sem mercado: o ícone do tipo, branco, num círculo da cor do tipo.
  static Future<Uint8List?> _typeBadge(IconData icon, Color color) async {
    try {
      const size = _largeIconSize;
      return await _paint(size, (canvas, rect) {
        canvas.drawOval(rect, Paint()..color = color);
        final glyph = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
              fontFamily: icon.fontFamily,
              package: icon.fontPackage,
              fontSize: size * 0.5,
              color: Colors.white,
            ),
          ),
        )..layout();
        glyph.paint(
            canvas,
            rect.center -
                Offset(glyph.width / 2, glyph.height / 2));
      });
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List?> _paint(
      int size, void Function(Canvas canvas, Rect rect) draw) async {
    final recorder = ui.PictureRecorder();
    final rect = Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble());
    draw(Canvas(recorder, rect), rect);
    final image = await recorder.endRecording().toImage(size, size);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return png?.buffer.asUint8List();
  }
}

/// `GET` simples com limite de tamanho; qualquer falha ⇒ `null`.
Future<Uint8List?> fetchImage(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
    return null;
  }
  final client = HttpClient()..connectionTimeout = RichNotification.maxWait;
  try {
    final response = await (await client.getUrl(uri)).close();
    if (response.statusCode != HttpStatus.ok ||
        response.contentLength > RichNotification.maxBytes) {
      return null;
    }
    final bytes = BytesBuilder(copy: false);
    // Um servidor que abre a ligação e deixa de enviar não prende o pedido.
    await for (final chunk in response.timeout(RichNotification.maxWait)) {
      bytes.add(chunk);
      if (bytes.length > RichNotification.maxBytes) return null;
    }
    return bytes.takeBytes();
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}
