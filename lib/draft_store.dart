import 'dart:convert';

import 'package:flutter/services.dart';

import 'draft.dart';

abstract interface class DraftStore {
  Future<Draft?> read();
  Future<List<Draft>> list();
  Future<void> write(Draft draft);
  Future<void> remove(String id);
  Future<void> clear();
}

class SecureDraftStore implements DraftStore {
  const SecureDraftStore();

  static const _channel = MethodChannel('dev.local.reflection_app/draft');
  // The application uses one UI isolate. Queue the entire read-modify-write,
  // including calls from separate store instances.
  static Future<void> _pending = Future.value();

  Future<T> _inOrder<T>(Future<T> Function() operation) {
    final result = _pending.then((_) => operation());
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Future<List<Draft>> list() => _inOrder(_load);

  @override
  Future<Draft?> read() async {
    final entries = await list();
    return entries.where((draft) => !draft.completed).firstOrNull;
  }

  @override
  Future<void> write(Draft draft) => _inOrder(() async {
    final entries = await _load();
    entries.removeWhere((entry) => entry.id == draft.id);
    entries.add(draft);
    await _save(entries);
  });

  @override
  Future<void> remove(String id) => _inOrder(() async {
    final entries = await _load();
    final count = entries.length;
    entries.removeWhere((entry) => entry.id == id);
    if (entries.length != count) await _save(entries);
  });

  @override
  Future<void> clear() => _inOrder(() async {
    final entries = await _load();
    final latest = entries.indexWhere((draft) => !draft.completed);
    if (latest < 0) return;
    entries.removeAt(latest);
    await _save(entries);
  });

  Future<List<Draft>> _load() async {
    final encoded = await _channel.invokeMethod<String>('read');
    if (encoded == null) return [];
    try {
      final json = jsonDecode(encoded);
      if (json is Map<String, dynamic> && json['schemaVersion'] == 1) {
        // The first release stored a single unfinished entry without an envelope.
        return [Draft.fromJson(json)];
      }
      if (json case {
        'schemaVersion': 2,
        'entries': final List<dynamic> items,
      }) {
        final ids = <String>{};
        final entries = <Draft>[];
        for (final item in items) {
          if (item is! Map<String, dynamic>) throw const FormatException();
          final entry = Draft.fromJson(item);
          if (!ids.add(entry.id)) throw const FormatException();
          entries.add(entry);
        }
        entries.sort((a, b) {
          final byDate = b.updatedAt.compareTo(a.updatedAt);
          return byDate == 0 ? a.id.compareTo(b.id) : byDate;
        });
        return entries;
      }
    } on FormatException {
      // A parser error can include the original diary text.
    }
    throw const FormatException('Не удалось прочитать записи.');
  }

  Future<void> _save(List<Draft> entries) {
    if (entries.isEmpty) return _channel.invokeMethod<void>('clear');
    final json = {
      'schemaVersion': 2,
      'entries': entries.map((entry) => entry.toJson()).toList(),
    };
    return _channel.invokeMethod<void>('write', jsonEncode(json));
  }
}
