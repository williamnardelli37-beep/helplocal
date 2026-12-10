import 'package:flutter/widgets.dart';

import '../theme/app_layout.dart';

/// `MaterialApp.builder`: limita o tamanho de texto do sistema a
/// [AppLayout.minTextScale]–[AppLayout.maxTextScale] (decisão A7).
Widget clampTextScale(BuildContext context, Widget? child) {
  final media = MediaQuery.of(context);
  return MediaQuery(
    data: media.copyWith(
      textScaler: media.textScaler.clamp(
        minScaleFactor: AppLayout.minTextScale,
        maxScaleFactor: AppLayout.maxTextScale,
      ),
    ),
    child: child ?? const SizedBox.shrink(),
  );
}
