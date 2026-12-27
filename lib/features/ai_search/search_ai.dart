import '../../core/network/server_api.dart';
import 'local_search_ai.dart';

export 'local_search_ai.dart' show SearchIntent;

/// Escolhe quem entende a busca: a nossa IA no aparelho (padrão) ou o Gemini
/// no servidor. Troque `AI_PROVIDER` para "gemini" no firebase_config.json.
class SearchAi {
  SearchAi._();
  static final SearchAi instance = SearchAi._();

  static const useGemini =
      String.fromEnvironment('AI_PROVIDER', defaultValue: 'local') == 'gemini';

  Future<SearchIntent> understand(String raw) async {
    final query = raw.trim();
    if (useGemini && query.isNotEmpty && ServerApi.available) {
      try {
        final data = await ServerApi.send('POST', '/ai/intent', {'query': query});
        return SearchIntent(
          type: data['type'] == 'place' ? 'place' : 'product',
          query: query,
          usedModel: true,
        );
      } catch (_) {
        // Sem o servidor, a nossa IA responde.
      }
    }
    return LocalSearchAi.instance.understand(query);
  }
}
