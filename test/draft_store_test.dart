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
  test('Черновик v1 остаётся в истории после создания второй записи', () async {
    final original = Draft.start('Отправил идею в рабочий чат.');
    storedJson = jsonEncode(original.toJson());
    expect((await store.list()).single.id, original.id);
    final another = Draft.start('Расскажу об идее на встрече.');
    await store.write(another);
    final collection = jsonDecode(storedJson!) as Map<String, dynamic>;
    expect(collection['schemaVersion'], 2);
    final restored = (await store.list()).singleWhere(
      (entry) => entry.id == original.id,
    );
    expect(restored.toJson(), original.toJson());
    expect((await store.list()).map((draft) => draft.id), [
      another.id,
      original.id,
    ]);
  });

  test('Параллельные сохранения и повторное завершение сохраняют обе записи без дубля', () async {
    final first = Draft.start('До вечера не было ответа.');
    final second = Draft.start('Созвонились с коллегой.');
    await Future.wait([store.write(first), store.write(second)]);
    final complete = first.withAnswer('emotion', 'Беспокойство').complete();
    await store.write(complete);
    await store.write(complete);
    final entries = await store.list();
    expect(entries, hasLength(2));
    expect((await store.read())!.id, second.id);
    final finished = entries.singleWhere((entry) => entry.id == first.id);
    expect(finished.completed, isTrue);
    expect(finished.answer('emotion'), 'Беспокойство');
    expect(finished.answer('optional-new'), isEmpty);
    final revised = finished.withAnswer('emotion', '');
    await store.write(revised);
    expect(
      (await store.list()).singleWhere((entry) => entry.id == first.id).answers,
      isNot(contains('emotion')),
    );
    await store.remove(first.id);
    expect((await store.list()).single.id, second.id);
    await store.remove(second.id);
    expect(await store.list(), isEmpty);
  });
  test('Записи дневника, опросника и незаконченной практики читаются из одного файла', () async {
    final journal = Draft.start('Идея для встречи.');
    final score = Draft.start(
      'Тревога',
      activityId: 'GAD-2',
    ).withAnswer('score', '4').complete();
    final practice = Draft.start(
      'Отложить беспокойство',
      activityId: 'worry_time',
    ).withAnswer('current_step', 'appointment');
    storedJson = jsonEncode(journal.toJson());
    await Future.wait([store.write(score), store.write(practice)]);
    final entries = await store.list();
    for (final expected in [journal, score, practice]) {
      expect(
        entries.singleWhere((entry) => entry.id == expected.id).toJson(),
        expected.toJson(),
      );
    }
    expect((await store.read())?.id, practice.id);
    await store.remove(practice.id);
    expect((await store.read())?.id, journal.id);
  });
}
