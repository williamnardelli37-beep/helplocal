/// Recurso `banner`.
class Banner {
  const Banner({
    required this.id,
    required this.title,
    this.tag,
    this.imageUrl,
    this.linkUrl,
    this.position = 0,
  });

  factory Banner.fromJson(Map<String, dynamic> json) => Banner(
        id: (json['id'] as num?)?.toInt() ?? 0,
        title: json['title'] as String,
        tag: json['tag'] as String?,
        imageUrl: json['image_url'] as String?,
        linkUrl: json['link_url'] as String?,
        position: (json['position'] as num?)?.toInt() ?? 0,
      );

  final int id;
  final String title;
  final String? tag;
  final String? imageUrl;
  final String? linkUrl;
  final int position;
}

/// Tipo de notificação (contrato v1.6, `type_info`). Os tipos são criados
/// no painel; `icon` e `color` vêm de catálogos fechados, mas uma app antiga
/// pode receber chaves que não conhece — a UI trata-as com valores por
/// omissão (ver `notification_catalog.dart`).
class NotificationTypeInfo {
  const NotificationTypeInfo({
    required this.key,
    this.name,
    required this.icon,
    required this.color,
    required this.category,
  });

  /// [fallbackKey] é o `type` da notificação: um `type_info` sem `key`
  /// continua a ser do tipo certo em vez de cair em `system`.
  factory NotificationTypeInfo.fromJson(
    Map<String, dynamic> json, {
    String? fallbackKey,
  }) =>
      NotificationTypeInfo(
        key: _text(json['key']) ?? fallbackKey ?? 'system',
        name: _text(json['name']),
        icon: _text(json['icon']) ?? 'bell',
        color: _text(json['color']) ?? 'teal',
        category: _text(json['category']) ?? 'system',
      );

  /// Servidor sem `type_info` (v1.5): os 4 tipos de sempre, sem nome.
  factory NotificationTypeInfo.legacy(String? key) => switch (key) {
        'news' => const NotificationTypeInfo(
            key: 'news', icon: 'megaphone', color: 'teal',
            category: 'new_features'),
        'offer' => const NotificationTypeInfo(
            key: 'offer', icon: 'tag', color: 'orange', category: 'offers'),
        'reward' => const NotificationTypeInfo(
            key: 'reward', icon: 'gift', color: 'success',
            category: 'rewards'),
        'system' || null => const NotificationTypeInfo(
            key: 'system', icon: 'shield', color: 'ink', category: 'system'),
        final other => NotificationTypeInfo(
            key: other, icon: 'bell', color: 'teal', category: 'system'),
      };

  final String key;

  /// Nome dado no painel (ex.: "Promoção relâmpago"); `null` num servidor
  /// antigo.
  final String? name;
  final String icon;
  final String color;
  final String category;
}

/// Texto não vazio, ou `null` (campo ausente, vazio ou de outro tipo).
String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

/// Estabelecimento ligado a uma notificação (v1.6).
class NotificationMarket {
  const NotificationMarket({required this.id, required this.name, this.logoUrl});

  /// `null` se o servidor mandar um `market` incompleto (sem `id` ou sem
  /// `name`): a notificação mostra-se sem mercado em vez de a lista
  /// inteira falhar.
  static NotificationMarket? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final name = _text(json['name']);
    if (id is! num || name == null) return null;
    return NotificationMarket(
      id: id.toInt(),
      name: name,
      logoUrl: _text(json['logo_url']),
    );
  }

  final int id;
  final String name;
  final String? logoUrl;
}

/// Recurso `notification`.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.createdAt,
    this.body,
    this.imageUrl,
    this.imageStillUrl,
    this.market,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final typeInfo = json['type_info'];
    final type = _text(json['type']);
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: typeInfo is Map<String, dynamic>
          ? NotificationTypeInfo.fromJson(typeInfo, fallbackKey: type)
          : NotificationTypeInfo.legacy(type),
      title: json['title'] as String,
      body: json['body'] as String?,
      imageUrl: _text(json['image_url']),
      imageStillUrl: _text(json['image_still_url']),
      market: NotificationMarket.tryParse(json['market']),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final int id;
  final NotificationTypeInfo type;
  final String title;
  final String? body;

  /// Imagem da campanha (2:1, HTTPS), opcional. Pode ser um GIF animado.
  final String? imageUrl;

  /// Versão sempre parada da imagem (1.º fotograma no caso de um GIF):
  /// mostra-se enquanto o GIF carrega e no lugar dele quando o sistema
  /// pede menos animação.
  final String? imageStillUrl;
  final NotificationMarket? market;
  final DateTime createdAt;
}

/// `GET/PUT /me/notification-preferences` (defaults `true`).
class NotificationPrefs {
  const NotificationPrefs({
    this.newFeatures = true,
    this.newsletter = true,
    this.offers = true,
    this.rewards = true,
    this.sounds = true,
  });

  factory NotificationPrefs.fromJson(Map<String, dynamic> json) =>
      NotificationPrefs(
        newFeatures: json['new_features'] as bool? ?? true,
        newsletter: json['newsletter'] as bool? ?? true,
        offers: json['offers'] as bool? ?? true,
        rewards: json['rewards'] as bool? ?? true,
        sounds: json['sounds'] as bool? ?? true,
      );

  final bool newFeatures;
  final bool newsletter;
  final bool offers;
  final bool rewards;
  final bool sounds;

  /// Chaves de UI (camelCase) ↔ API (snake_case).
  static const keys = ['newFeatures', 'newsletter', 'offers', 'rewards', 'sounds'];

  bool operator [](String key) => switch (key) {
        'newFeatures' => newFeatures,
        'newsletter' => newsletter,
        'offers' => offers,
        'rewards' => rewards,
        'sounds' => sounds,
        _ => false,
      };

  NotificationPrefs withKey(String key, bool value) => NotificationPrefs(
        newFeatures: key == 'newFeatures' ? value : newFeatures,
        newsletter: key == 'newsletter' ? value : newsletter,
        offers: key == 'offers' ? value : offers,
        rewards: key == 'rewards' ? value : rewards,
        sounds: key == 'sounds' ? value : sounds,
      );

  Map<String, dynamic> toJson() => {
        'new_features': newFeatures,
        'newsletter': newsletter,
        'offers': offers,
        'rewards': rewards,
        'sounds': sounds,
      };
}
