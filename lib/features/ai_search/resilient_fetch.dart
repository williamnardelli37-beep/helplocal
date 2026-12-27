/// Repete falhas passageiras e guarda o último resultado bom.
class ResilientFetch<T> {
  ResilientFetch({
    this.attempts = 3,
    this.fresh = const Duration(minutes: 10),
    this.stale = const Duration(hours: 2),
    this.pause = const Duration(milliseconds: 400),
  });

  final int attempts;
  final Duration fresh, stale, pause;
  final _cache = <String, ({DateTime at, T value})>{};

  Future<T> run(String key, Future<T> Function() load) async {
    final saved = _cache[key];
    final age = saved == null ? null : DateTime.now().difference(saved.at);
    if (age != null && age < fresh) return saved!.value;
    for (var i = 1;; i++) {
      try {
        final value = await load();
        _cache[key] = (at: DateTime.now(), value: value);
        return value;
      } catch (_) {
        if (i >= attempts) {
          // Preço recente é melhor que nada; velho demais não serve.
          if (age != null && age < stale) return saved!.value;
          rethrow;
        }
        await Future<void>.delayed(pause * i);
      }
    }
  }
}
