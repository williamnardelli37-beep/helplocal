/// Lugar de um preço entre os que estão a ser comparados.
///
/// É calculado **pelo valor, nunca pela posição na lista**: a lista pode
/// vir ordenada por distância, e o destaque do mais barato tem de
/// continuar certo, esteja ele onde estiver.
enum PriceRank {
  /// O mais barato (verde em destaque). Em empate, todos os empatados.
  best,

  /// Todos os outros — ou fora da comparação.
  neutral,
}

/// Classifica cada valor (em centavos). `null` = fora da comparação (por
/// exemplo um cabaz com itens em falta): fica neutro e não conta para o
/// mínimo.
///
/// - igual ao mínimo → [PriceRank.best] (empate: todos os empatados);
/// - um só valor → `best`;
/// - os restantes → [PriceRank.neutral] (a diferença para o mais barato
///   mostra-se à parte, a vermelho).
List<PriceRank> rankPrices(List<int?> cents) {
  final compared = cents.whereType<int>();
  if (compared.isEmpty) return List.filled(cents.length, PriceRank.neutral);
  final min = compared.reduce((a, b) => a < b ? a : b);
  return [
    for (final c in cents) c == min ? PriceRank.best : PriceRank.neutral,
  ];
}
