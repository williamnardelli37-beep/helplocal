import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Par de cores de um tipo de notificação na app.
typedef NotificationTone = ({Color foreground, Color background});

/// Catálogos do contrato v1.6 do lado da app. Um ícone novo no painel só
/// existe depois de uma versão nova da app: até lá, uma chave desconhecida
/// cai no ícone da marca — nunca rebenta.
abstract final class NotificationCatalog {
  static const _icons = <String, IconData>{
    'megaphone': Icons.campaign_rounded,
    'tag': Icons.local_offer_rounded,
    'gift': Icons.card_giftcard_rounded,
    'shield': Icons.shield_rounded,
    'cart': Icons.shopping_cart_rounded,
    'store': Icons.store_rounded,
    'star': Icons.star_rounded,
    'clock': Icons.schedule_rounded,
    'fuel': Icons.local_gas_station_rounded,
    'trending_down': Icons.trending_down_rounded,
    'info': Icons.info_rounded,
    'bell': Icons.notifications_rounded,
  };

  static const _colors = <String, Color>{
    // O crachá da notificação tem um glifo branco por cima: cada cor
    // aguenta pelo menos 3:1 com branco (o laranja e o amarelo vivos não).
    'teal': AppColors.teal,
    'orange': AppColors.orangeStrong,
    'success': AppColors.success,
    'warning': AppColors.warningDark,
    'danger': AppColors.error,
    // O DS mobile não tem um "info" próprio: o teal escuro faz esse papel.
    'info': AppColors.tealDark,
    'ink': AppColors.ink,
  };

  /// Cor do tipo na app: texto/ícone sobre o fundo suave do mesmo tom,
  /// só com tokens do DS e com contraste de texto (4,5:1) — também sobre
  /// a superfície branca, onde vai a etiqueta do tipo.
  static const _tones = <String, NotificationTone>{
    'teal': (foreground: AppColors.tealDark, background: AppColors.tealSoft),
    'orange': (
      foreground: AppColors.orangeDark,
      background: AppColors.orangeSoft,
    ),
    'success': (
      foreground: AppColors.priceBest,
      background: AppColors.priceBestSoft,
    ),
    // O amarelo não aguenta texto: tinta sobre o suave.
    'warning': (foreground: AppColors.ink, background: AppColors.warningSoft),
    'danger': (
      foreground: AppColors.error,
      background: AppColors.priceHighSoft,
    ),
    'info': (foreground: AppColors.tealDark, background: AppColors.tealSoft),
    'ink': (foreground: AppColors.ink, background: AppColors.background),
  };

  static const fallbackTone = (
    foreground: AppColors.tealDark,
    background: AppColors.tealSoft,
  );

  static NotificationTone tone(String key) => _tones[key] ?? fallbackTone;

  /// Cores de acento do sistema (crachá com glifo branco).
  static Iterable<Color> get accentColors => [..._colors.values, fallbackColor];
  static Iterable<NotificationTone> get tones => _tones.values;

  static const fallbackIcon = Icons.notifications_outlined;
  static const fallbackColor = AppColors.teal;

  /// Recurso Android da silhueta da marca (barra de estado).
  static const brandDrawable = 'ic_stat_notification';

  static IconData icon(String key) => _icons[key] ?? fallbackIcon;
  /// Cor de acento da notificação **do sistema** (Android). Na app usa-se
  /// [tone].
  static Color color(String key) => _colors[key] ?? fallbackColor;

  /// Drawable monocromático em `res/drawable/ic_stat_<chave>.xml`.
  static String drawable(String key) =>
      _icons.containsKey(key) ? 'ic_stat_$key' : brandDrawable;

  static bool knowsIcon(String key) => _icons.containsKey(key);
}
