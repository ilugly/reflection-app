import 'dart:convert';

import 'package:flutter/services.dart';

import 'draft.dart';

abstract interface class DraftStore {
  Future<Draft?> read();
  Future<void> write(Draft draft);
  Future<void> clear();
}

class SecureDraftStore implements DraftStore {
  const SecureDraftStore();

  static const _channel = MethodChannel('dev.local.reflection_app/draft');

  @override
  Future<Draft?> read() async {
    final encoded = await _channel.invokeMethod<String>('read');
    if (encoded == null) return null;
    try {
      final json = jsonDecode(encoded);
      if (json is Map<String, dynamic>) return Draft.fromJson(json);
    } on FormatException {
      // A parser error can include the original diary text.
    }
    throw const FormatException('Не удалось прочитать черновик.');
  }

  @override
  Future<void> write(Draft draft) =>
      _channel.invokeMethod<void>('write', jsonEncode(draft.toJson()));

  @override
  Future<void> clear() => _channel.invokeMethod<void>('clear');
}
