import 'dart:convert';

import 'package:flutter/services.dart';

/// Each journal owns one shared instance to serialize its read-modify-write.
class ProtectedJournalFile<T> {
  ProtectedJournalFile(
    String name, {
    required this.empty,
    required this.decode,
    required this.encode,
  }) : _channel = MethodChannel('dev.local.reflection_app/$name');

  final T Function() empty;
  final T Function(Map<String, dynamic>) decode;
  final Map<String, Object?> Function(T) encode;
  final MethodChannel _channel;
  Future<void>? _pending;

  Future<T> read() => _inOrder(_read);

  Future<void> update(T Function(T) change) => _inOrder(() async {
    final current = await _read();
    final updated = change(current);
    if (!identical(current, updated)) {
      await _channel.invokeMethod<void>(
        'write',
        jsonEncode({'schemaVersion': 1, ...encode(updated)}),
      );
    }
  });

  Future<T> _read() async {
    final source = await _channel.invokeMethod<String>('read');
    if (source == null) return empty();
    try {
      final json = jsonDecode(source);
      if (json case {'schemaVersion': 1}) {
        return decode(json as Map<String, dynamic>);
      }
    } catch (_) {
      // Parsing errors may include the original input.
    }
    throw const FormatException('Не удалось прочитать записи.');
  }

  Future<R> _inOrder<R>(Future<R> Function() operation) async {
    final previous = _pending;
    final result = previous == null
        ? operation()
        : previous.then((_) => operation());
    final completion = result.then<void>((_) {}, onError: (Object _) {});
    _pending = completion;
    try {
      return await result;
    } finally {
      if (identical(_pending, completion)) _pending = null;
    }
  }
}
