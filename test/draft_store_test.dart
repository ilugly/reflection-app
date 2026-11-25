import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reflection_app/draft.dart';
import 'package:reflection_app/draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.local.reflection_app/draft');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const store = SecureDraftStore();
  String? storedJson;

  setUp(() {
    storedJson = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'read':
          return storedJson;
        case 'write':
          storedJson = call.arguments as String;
          return null;
        case 'clear':
          storedJson = null;
          return null;
        default:
          throw MissingPluginException(call.method);
      }
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'После записи и чтения сохранены фраза, идентификатор и время',
    () async {
      expect(await store.read(), isNull);
      final draft = Draft.start('Отправил идею в рабочий чат.');
      await store.write(draft);
      final restored = (await store.read())!;
      expect(restored.situation, draft.situation);
      expect(restored.id, draft.id);
      expect(restored.createdAt.isAtSameMomentAs(draft.createdAt), isTrue);
      expect(restored.updatedAt.isAtSameMomentAs(draft.updatedAt), isTrue);
      await store.clear();
      expect(await store.read(), isNull);
    },
  );

  test('Запись из схемы v1 открывается с прежним ответом; правка сохраняет остальные ключи', () async {
    final fixture = {
      'schemaVersion': 1,
      'exerciseVersion': 1,
      'id': 'fixture-v1',
      'state': 'draft',
      'createdAt': '2026-11-25T15:10:00.000Z',
      'updatedAt': '2026-11-25T15:11:00.000Z',
      'answers': {'situation': 'До вечера никто не ответил.'},
    };
    storedJson = jsonEncode(fixture);
    final old = (await store.read())!;
    expect(old.situation, 'До вечера никто не ответил.');
    fixture['answers'] = {
      'situation': old.situation,
      'optional': 'Вымышленный ответ.',
    };
    storedJson = jsonEncode(fixture);
    final draft = (await store.read())!;
    await store.write(draft.withSituation('Ответ пришёл позже.'));
    final updated = (await store.read())!;
    expect(updated.id, old.id);
    expect(updated.createdAt, old.createdAt);
    expect(updated.situation, 'Ответ пришёл позже.');
    expect(updated.answers['optional'], 'Вымышленный ответ.');
  });
}
