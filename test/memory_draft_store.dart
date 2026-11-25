import 'dart:async';

import 'package:reflection_app/draft.dart';
import 'package:reflection_app/draft_store.dart';

class MemoryDraftStore implements DraftStore {
  Draft? persisted;
  final attempts = <String>[];
  Completer<void>? nextWrite;

  @override
  Future<Draft?> read() async => persisted;

  @override
  Future<void> write(Draft draft) async {
    attempts.add(draft.situation);
    final gate = nextWrite;
    nextWrite = null;
    if (gate != null) await gate.future;
    persisted = draft;
  }

  @override
  Future<void> clear() async {
    persisted = null;
  }
}
