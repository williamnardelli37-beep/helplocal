import 'package:url_launcher/url_launcher.dart';

/// Abre a rota no Google Maps (não precisa de chave de API).
Future<bool> openGoogleRoute(String destination) => launchUrl(
      Uri.https('www.google.com', '/maps/dir/',
          {'api': '1', 'destination': destination}),
      mode: LaunchMode.externalApplication,
    );
