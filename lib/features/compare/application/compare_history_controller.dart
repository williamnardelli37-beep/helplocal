import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/money.dart';

/// Registo de uma comparação feita (histórico local, E2).
class CompareEntry {
  const CompareEntry({
    required this.when,
    required this.itemCount,
    required this.bestMarketId,
    required this.bestTradeName,
    required this.bestTotalCents,
  });

  /// Tolerante ao formato anterior (`bestMarket` texto, `bestTotal` num).
  factory CompareEntry.fromJson(Map<String, dynamic> json) => CompareEntry(
        when: DateTime.parse(json['when'] as String),
        itemCount: (json['itemCount'] as num?)?.toInt() ?? 0,
        bestMarketId: (json['bestMarketId'] as num?)?.toInt() ?? 0,
        bestTradeName:
            (json['bestTradeName'] ?? json['bestMarket'] ?? '').toString(),
        bestTotalCents: (json['bestTotalCents'] as num?)?.toInt() ??
            moneyToCents(json['bestTotal']),
      );

  final DateTime when;
  final int itemCount;
  final int bestMarketId;
  final String bestTradeName;
  final int bestTotalCents;

  Map<String, dynamic> toJson() => {
        'when': when.toIso8601String(),
        'itemCount': itemCount,
        'bestMarketId': bestMarketId,
        'bestTradeName': bestTradeName,
        'bestTotalCents': bestTotalCents,
      };
}

class CompareHistoryController extends AsyncNotifier<List<CompareEntry>> {
  static const _key = 'compare.history';
  static const _max = 20;

  @override
  Future<List<CompareEntry>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) throw const FormatException('Histórico inválido');
      return [
        for (final entry in decoded)
          if (entry is Map)
            CompareEntry.fromJson(Map<String, dynamic>.from(entry)),
      ];
    } catch (_) {
      // Um histórico antigo/corrompido não deve impedir a abertura do app.
      await prefs.remove(_key);
      return const [];
    }
  }

  Future<void> add(CompareEntry entry) async {
    final items = <CompareEntry>[entry, ...(state.value ?? const [])]
        .take(_max)
        .toList();
    state = AsyncData(items);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode([for (final e in items) e.toJson()]));
  }
}

final compareHistoryProvider =
    AsyncNotifierProvider<CompareHistoryController, List<CompareEntry>>(
        CompareHistoryController.new);
