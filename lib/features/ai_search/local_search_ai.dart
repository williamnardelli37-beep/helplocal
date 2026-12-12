import 'dart:async';
import 'dart:convert';

import 'package:llamadart/llamadart.dart';

/// IA local minúscula usada somente para entender a intenção da pesquisa.
/// O modelo é baixado sob demanda, fica em cache e é descarregado após 90 s sem uso.
class LocalSearchAi {
  LocalSearchAi._();
  static final LocalSearchAi instance = LocalSearchAi._();

  static const modelUri =
      'hf://unsloth/SmolLM2-135M-Instruct-GGUF/SmolLM2-135M-Instruct-Q4_K_M.gguf';

  LlamaEngine? _engine;
  Future<LlamaEngine>? _loading;
  Timer? _idleTimer;

  Future<LlamaEngine> _getEngine() async {
    if (_engine != null) return _engine!;
    if (_loading != null) return _loading!;
    _loading = LlamaEngine.load(
      LlamaModel(ModelSource.parse(modelUri)),
      params: const ModelParams(
        contextSize: 512,
        device: ComputeDevice.cpu,
        gpuLayers: 0,
        numberOfThreads: 1,
        numberOfThreadsBatch: 1,
        maxParallelSequences: 1,
        useMmap: true,
        useMlock: false,
      ),
    );
    try {
      _engine = await _loading!;
      return _engine!;
    } finally {
      _loading = null;
    }
  }

  void _scheduleUnload() {
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(seconds: 90), () async {
      final engine = _engine;
      _engine = null;
      if (engine != null) await engine.dispose();
    });
  }

  /// Retorna a intenção product/place; o texto original nunca é reescrito pelo modelo.
  /// Em falha de download/runtime, usa classificação local simples como contingência.
  Future<SearchIntent> understand(String raw) async {
    final fallback = SearchIntent(
      type: _looksLikePlace(raw) ? 'place' : 'product',
      query: raw.trim(),
      usedModel: false,
    );
    try {
      final engine = await _getEngine();
      final prompt = '''Classify this search for a Brazilian shopping app.
Return ONLY one valid JSON object, no markdown:
{"type":"product"} or {"type":"place"}
Use type=place only if the user asks for a physical location such as a nearby supermarket, pharmacy, gas station, electric vehicle charging station or bakery. Otherwise use product.
The input is Portuguese. Do not answer the user and do not rewrite the search text.
Search: ${jsonEncode(raw)}''';
      final answer = await engine.create(
        [
          const LlamaChatMessage.fromText(
            role: LlamaChatRole.system,
            text: 'You classify search requests. Preserve product names exactly. Return only valid JSON.',
          ),
          LlamaChatMessage.fromText(role: LlamaChatRole.user, text: prompt),
        ],
        params: const GenerationParams(maxTokens: 64),
      ).text().timeout(const Duration(seconds: 25));
      _scheduleUnload();
      final start = answer.indexOf('{');
      final end = answer.lastIndexOf('}');
      if (start < 0 || end <= start) return fallback;
      final data = jsonDecode(answer.substring(start, end + 1)) as Map<String, dynamic>;
      final type = data['type'] == 'place' ? 'place' : 'product';
      return SearchIntent(
        type: type,
        query: raw.trim(),
        usedModel: true,
      );
    } catch (_) {
      if (_engine != null) _scheduleUnload();
      // Falha do modelo nunca bloqueia a busca online.
      return fallback;
    }
  }

  static bool _looksLikePlace(String value) {
    final q = _fold(value);
    const terms = [
      'perto de mim', 'proximo de mim', 'perto', 'onde fica', 'loja',
      'supermercado', 'mercado perto', 'posto', 'gasolina', 'diesel', 'gnv',
      'combustivel', 'carregador', 'recarga', 'eletrico', 'farmacia', 'padaria',
      'acougue', 'hortifruti', 'restaurante',
    ];
    return terms.any(q.contains);
  }

  static String _fold(String value) => value.toLowerCase()
      .replaceAll('á', 'a').replaceAll('à', 'a').replaceAll('ã', 'a')
      .replaceAll('â', 'a').replaceAll('é', 'e').replaceAll('ê', 'e')
      .replaceAll('í', 'i').replaceAll('ó', 'o').replaceAll('ô', 'o')
      .replaceAll('õ', 'o').replaceAll('ú', 'u').replaceAll('ç', 'c');
}

class SearchIntent {
  const SearchIntent({required this.type, required this.query, required this.usedModel});
  final String type;
  final String query;
  final bool usedModel;
}
