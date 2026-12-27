import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/cloud_notes.dart';
import '../auth/application/auth_controller.dart';
import 'note.dart';

/// Notas salvas no aparelho, separadas por usuário.
class NotesStore extends AsyncNotifier<List<Note>> {
  String _key = 'notes';

  @override
  Future<List<Note>> build() async {
    final user = ref.watch(authControllerProvider).value?.user;
    _key = 'notes.${user?.id ?? 0}';
    final prefs = await SharedPreferences.getInstance();
    var raw = prefs.getString(_key);
    if (user != null && await CloudNotes.signedIn()) {
      try {
        final remote = await CloudNotes.read();
        // Alteração feita sem internet tem prioridade sobre a nuvem.
        if (remote == null || (prefs.getBool('$_key.pending') ?? false)) {
          if (raw != null) await _upload(raw);
        } else {
          raw = remote;
          await prefs.setString(_key, remote);
          await prefs.setBool('$_key.pending', false);
        }
      } catch (_) {
        // Sem internet: usa as notas do aparelho.
      }
    }
    if (raw == null) return const [];
    return [
      for (final j in jsonDecode(raw) as List)
        Note.fromJson(j as Map<String, dynamic>),
    ];
  }

  Future<void> _upload(String json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_key.pending', true);
    if (!CloudNotes.available) return;
    try {
      await CloudNotes.write(json);
      await prefs.setBool('$_key.pending', false);
    } catch (error) {
      // Fica pendente e é enviada na próxima abertura.
      debugPrint('Notas não enviadas: $error');
    }
  }

  Future<void> _save(List<Note> notes) async {
    state = AsyncData(notes);
    final json = jsonEncode([for (final n in notes) n.toJson()]);
    await (await SharedPreferences.getInstance()).setString(_key, json);
    await _upload(json);
  }

  Future<void> add(Note note) async => _save([note, ...await future]);

  Future<void> remove(int id) async =>
      _save([for (final n in await future) if (n.id != id) n]);

  Future<void> toggle(int id, int index) async => _save([
        for (final n in await future)
          n.id != id
              ? n
              : Note(id: n.id, store: n.store, items: [
                  for (var i = 0; i < n.items.length; i++)
                    i == index ? n.items[i].toggled() : n.items[i],
                ]),
      ]);
}

final notesProvider =
    AsyncNotifierProvider<NotesStore, List<Note>>(NotesStore.new);

void openNotes(BuildContext context) =>
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute<void>(builder: (_) => const NotesScreen()));

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(notesProvider).value ?? const <Note>[];
    final store = ref.read(notesProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Notas')),
      body: notes.isEmpty
          ? const Center(child: Text('Nenhuma nota salva ainda.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final note in notes)
                  Card(
                    key: ValueKey(note.id),
                    child: ExpansionTile(
                      initiallyExpanded: note.id == notes.first.id,
                      title: Text(note.store),
                      subtitle: Text('${note.date} · ${Note.money(note.total)}'),
                      children: [
                        for (var i = 0; i < note.items.length; i++)
                          CheckboxListTile(
                            value: note.items[i].done,
                            onChanged: (_) => store.toggle(note.id, i),
                            title: Text(
                                '${note.items[i].quantity}x ${note.items[i].name}'),
                            subtitle: Text(note.items[i].cents == null
                                ? 'Sem preço neste mercado'
                                : Note.money(note.items[i].cents!)),
                          ),
                        OverflowBar(children: [
                          TextButton.icon(
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              await Clipboard.setData(
                                  ClipboardData(text: note.text));
                              messenger.showSnackBar(const SnackBar(
                                  content: Text('Lista copiada.')));
                            },
                            icon: const Icon(Icons.copy),
                            label: const Text('Copiar'),
                          ),
                          TextButton.icon(
                            onPressed: () => store.remove(note.id),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Excluir'),
                          ),
                        ]),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
