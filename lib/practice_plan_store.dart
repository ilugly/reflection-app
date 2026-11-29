import 'dart:convert';

import 'package:flutter/services.dart';

import 'practice_plan.dart';

abstract interface class PracticePlanStore {
  Future<PracticeProgram> read();
  Future<PracticeProgram> update(
    PracticeProgram Function(PracticeProgram) change,
  );
}

class SecurePracticePlanStore implements PracticePlanStore {
  const SecurePracticePlanStore();

  static const _channel = MethodChannel(
    'dev.local.reflection_app/practice_plan',
  );
  static Future<void>? _pending;

  @override
  Future<PracticeProgram> read() => _inOrder(_load);

  @override
  Future<PracticeProgram> update(
    PracticeProgram Function(PracticeProgram) change,
  ) => _inOrder(() async {
    final current = await _load();
    final updated = change(current);
    if (!identical(current, updated)) {
      await _channel.invokeMethod<void>('write', jsonEncode(updated.toJson()));
    }
    return updated;
  });

  Future<T> _inOrder<T>(Future<T> Function() operation) async {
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

  Future<PracticeProgram> _load() async {
    final encoded = await _channel.invokeMethod<String>('read');
    if (encoded == null) return const PracticeProgram.empty();
    try {
      return PracticeProgram.fromJson(
        jsonDecode(encoded) as Map<String, dynamic>,
      );
    } catch (_) {
      throw const FormatException('Не удалось прочитать личный план.');
    }
  }
}
