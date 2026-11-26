import 'dart:async';

import 'package:reflection_app/draft.dart';
import 'package:reflection_app/draft_store.dart';

class MemoryDraftStore implements DraftStore {
  final _entries = <String, Draft>{};
  final attempts = <String>[];
  Completer<void>? nextWrite;

  Draft? get persisted => _entries.values.lastOrNull;

  @override
  Future<Draft?> read() async =>
      (await list()).where((entry) => !entry.completed).firstOrNull;

  @override
  Future<List<Draft>> list() async =>
      _entries.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  @override
  Future<void> write(Draft draft) async {
    attempts.add(draft.situation);
    final gate = nextWrite;
    nextWrite = null;
    if (gate != null) await gate.future;
    _entries[draft.id] = draft;
  }

  @override
  Future<void> remove(String id) async => _entries.remove(id);

  @override
  Future<void> clear() async {
    final active = await read();
    if (active != null) await remove(active.id);
  }
}
