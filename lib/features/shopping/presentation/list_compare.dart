import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/server_api.dart';
import '../../../core/utils/google_maps.dart';
import '../../../core/utils/money.dart';
import '../../ai_search/ai_search_client.dart';
import '../../ai_search/search_ai.dart';
import '../../cart/application/cart_controller.dart';
import '../../map/application/nearby_origin.dart';
import '../../markets/presentation/catalog_products.dart';
import '../../notes/note.dart';
import '../../notes/notes_screen.dart';
import '../application/best_store.dart';

final _request = ValueNotifier<int>(0);
final compareViews = ValueNotifier<int>(0);

/// Compara no painel ao lado (telas largas) ou abre uma nova tela.
void openListCompare(BuildContext context, {bool start = true}) {
  if (compareViews.value > 0) {
    if (start) _request.value++;
    return;
  }
  Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
    builder: (_) => Scaffold(
      appBar: AppBar(title: const Text('Comparar lista')),
      body: ListCompareView(start: start),
    ),
  ));
}

class ListCompareView extends ConsumerStatefulWidget {
  const ListCompareView({super.key, this.start = false});
  final bool start;

  @override
  ConsumerState<ListCompareView> createState() => _ListCompareViewState();
}

class _ListCompareViewState extends ConsumerState<ListCompareView> {
  final _text = TextEditingController();
  final _choices = <String, Offer>{};
  List<Wanted> _list = const [];
  List<List<Offer>> _offers = const [];
  bool _loading = false;
  String? _error;
  Future<AiSearchResult>? _nearby;
  Future<String>? _advice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => compareViews.value++);
    _request.addListener(_compare);
    if (widget.start) WidgetsBinding.instance.addPostFrameCallback((_) => _compare());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) => compareViews.value--);
    _request.removeListener(_compare);
    _text.dispose();
    super.dispose();
  }

  Future<void> _compare() async {
    if (_loading || !mounted) return;
    final cart = ref.read(cartControllerProvider).value ?? const CartState();
    final list = <Wanted>[
      for (final item in cart.items)
        (name: item.product.name, quantity: item.quantity),
      ...parseList(_text.text),
    ];
    if (list.isEmpty) {
      setState(() => _error = 'Adicione produtos ou digite sua lista.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _offers = const [];
      _choices.clear();
      _advice = null;
    });
    final client = ref.read(aiSearchClientProvider);
    try {
      final offers = <List<Offer>>[];
      var failed = 0;
      for (final item in list) {
        var found = const <AiProduct>[];
        try {
          found = await client.searchProducts(
              words(item.name).take(3).join(' '),
              interpret: false);
        } catch (_) {
          failed++;
        }
        if (!mounted) return;
        offers.add([
          for (final p in found)
            if (p.price != null)
              (
                store: p.source.split(' • ').first,
                title: p.title,
                cents: (p.price! * 100).round(),
                image: p.image ?? '',
              ),
        ]);
      }
      if (failed == list.length) throw StateError('sem catálogos');
      setState(() {
        if (failed > 0) _error = '$failed item(ns) sem resposta. Toque em COMPARAR de novo.';
        _list = list;
        _offers = offers;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Não consegui consultar os catálogos.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _swap(String store, int i) async {
    final type = words(_list[i].name);
    final options = [
      for (final o in _offers[i])
        if (o.store == store && type.isNotEmpty && words(o.title).contains(type.first)) o,
    ];
    final chosen = await showDialog<Offer>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: const Text('Trocar produto'),
        children: [
          if (options.isEmpty)
            const Padding(
                padding: EdgeInsets.all(24), child: Text('Sem outras opções.')),
          for (final o in options)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialog).pop(o),
              child: Text('${o.title} · ${formatCents(o.cents)}'),
            ),
        ],
      ),
    );
    if (chosen != null && mounted) {
      setState(() {
        _choices['$store|$i'] = chosen;
        _advice = null;
      });
    }
  }

  Future<void> _finish(StoreTotal s) async {
    await ref.read(notesProvider.notifier).add(Note(
          id: DateTime.now().millisecondsSinceEpoch,
          store: s.store,
          items: [
            for (var i = 0; i < _list.length; i++)
              NoteItem(s.picks[i]?.title ?? _list[i].name, _list[i].quantity,
                  s.picks[i]?.cents),
          ],
        ));
    // A nota já está salva: agora pode esvaziar o carrinho e a lista digitada.
    if (!mounted) return;
    await ref.read(cartControllerProvider.notifier).clear();
    if (!mounted) return;
    setState(() {
      _text.clear();
      _list = const [];
      _offers = const [];
      _choices.clear();
    });
    openNotes(context);
  }

  Widget _store(List<StoreTotal> ranked, int index) {
    final s = ranked[index];
    final best = index == 0;
    // Só há economia comparável entre listas completas.
    final others = ranked.skip(1).where((o) => o.missing.isEmpty);
    final saving = best && s.missing.isEmpty && others.isNotEmpty
        ? others.first.cents - s.cents
        : 0;
    final extra = !best && s.missing.isEmpty && ranked.first.missing.isEmpty
        ? s.cents - ranked.first.cents
        : 0;
    return Card(
      child: Column(children: [
        ExpansionTile(
          title: Text(best ? '${s.store}: melhor opção' : s.store),
          subtitle: Text([
            '${_list.length - s.missing.length} de ${_list.length} itens',
            if (saving > 0) 'economia de ${formatCents(saving)}',
            if (extra > 0) '${formatCents(extra)} a mais',
          ].join(' · ')),
          trailing: Text(formatCents(s.cents)),
          children: [
            for (var i = 0; i < _list.length; i++)
              ListTile(
                leading: Image.network(
                  s.picks[i]?.image ?? '',
                  width: 40,
                  height: 40,
                  errorBuilder: (_, _, _) => const Icon(Icons.shopping_bag_outlined),
                ),
                title: Text(s.picks[i]?.title ?? '${_list[i].name}: não encontrado'),
                subtitle: s.picks[i] == null
                    ? null
                    : Text('${_list[i].quantity} × ${formatCents(s.picks[i]!.cents)}'),
                trailing: TextButton(
                  onPressed: () => _swap(s.store, i),
                  child: const Text('Trocar'),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
              onPressed: () => _finish(s),
              icon: const Icon(Icons.check),
              label: const Text('Finalizar aqui'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => openGoogleRoute('supermercado ${s.store}'),
              icon: const Icon(Icons.directions),
              label: Text('Direcionar para o ${s.store}'),
            ),
          ]),
        ),
      ]),
    );
  }

  Future<String> _askAdvice(List<StoreTotal> ranked) async {
    final data = await ServerApi.send('POST', '/ai/advise', {
      'items': _list.length,
      'stores': [
        for (final s in ranked.take(10))
          {'store': s.store, 'cents': s.cents, 'missing': s.missing.length},
      ],
    });
    return data['advice'] as String;
  }

  Widget _adviceCard(List<StoreTotal> ranked) => Card(
        child: _advice == null
            ? ListTile(
                leading: const Icon(Icons.auto_awesome),
                title: const Text('Pedir opinião da IA'),
                onTap: () => setState(() => _advice = _askAdvice(ranked)),
              )
            : FutureBuilder<String>(
                future: _advice,
                builder: (context, snap) => snap.hasError
                    ? ListTile(
                        title: const Text('IA indisponível. Tentar novamente'),
                        onTap: () => setState(() => _advice = null),
                      )
                    : snap.hasData
                        ? ListTile(
                            leading: const Icon(Icons.auto_awesome),
                            title: Text(snap.data!),
                          )
                        : const LinearProgressIndicator(),
              ),
      );

  Widget _routeTile(String name, String detail, String destination) => Card(
        child: ListTile(
          title: Text(name),
          subtitle: Text(detail),
          trailing: TextButton.icon(
            onPressed: () => openGoogleRoute(destination),
            icon: const Icon(Icons.directions),
            label: const Text('Rota'),
          ),
        ),
      );

  /// Outros mercados do mapa: entram só como rota, sem preço.
  Widget _nearbyStores() {
    final origin = ref.watch(exactOriginProvider);
    if (origin == null) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Text('Ative a localização para ver outros mercados por perto.'),
      );
    }
    _nearby ??= ref
        .read(aiSearchClientProvider)
        .search('supermercado', origin, radiusKm: 8, useAi: false);
    return FutureBuilder<AiSearchResult>(
      future: _nearby,
      builder: (context, snap) {
        if (snap.hasError) {
          return TextButton(
            onPressed: () => setState(() => _nearby = null),
            child: const Text('Mapa indisponível. Tentar novamente'),
          );
        }
        if (!snap.hasData) return const LinearProgressIndicator();
        final others = [
          for (final p in snap.data!.places)
            if (!catalogStores
                .any((n) => p.name.toLowerCase().contains(n.toLowerCase())))
              p,
        ].take(8);
        if (others.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Outros mercados por perto (sem preço online)'),
          ),
          for (final p in others)
            _routeTile(p.name, '${p.distanceKm.toStringAsFixed(1)} km',
                '${p.point.latitude},${p.point.longitude}'),
        ]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Carrinho alterado: o resultado antigo deixa de valer.
    ref.listen(cartControllerProvider, (_, _) => setState(() {
          _offers = const [];
          _advice = null;
        }));
    final ranked = _offers.isEmpty
        ? const <StoreTotal>[]
        : rankStores(_list, _offers, _choices);
    final split = ranked.isEmpty ? null : splitTotal(_list, ranked);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => openNotes(context),
            icon: const Icon(Icons.sticky_note_2_outlined),
            label: const Text('Minhas notas'),
          ),
        ),
        TextField(
          controller: _text,
          minLines: 3,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Digite ou cole itens extras, um por linha:\n2x leite integral 1L\narroz 5kg',
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _loading ? null : _compare,
          child: Text(_loading ? 'Comparando...' : 'COMPARAR'),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.all(12), child: Text(_error!)),
        if (_offers.isNotEmpty && ranked.isEmpty)
          const Padding(padding: EdgeInsets.all(12), child: Text('Nenhum item encontrado.')),
        if (ranked.isNotEmpty && SearchAi.useGemini && ServerApi.available)
          _adviceCard(ranked),
        for (var i = 0; i < ranked.length; i++) _store(ranked, i),
        // Sem nenhum item no catálogo, o mercado continua como opção de rota.
        if (_offers.isNotEmpty)
          for (final name in catalogStores)
            if (!ranked.any((s) => s.store == name))
              _routeTile(name, 'Nenhum item da lista no catálogo', 'supermercado $name'),
        if (_offers.isNotEmpty) _nearbyStores(),
        if (split != null && ranked.first.missing.isEmpty && split < ranked.first.cents)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('Dividindo a compra: ${formatCents(split)} (menos ${formatCents(ranked.first.cents - split)}).'),
          ),
        if (ranked.isNotEmpty)
          const Text('Preços online, sem entrega. Confira antes de comprar.'),
      ],
    );
  }
}
