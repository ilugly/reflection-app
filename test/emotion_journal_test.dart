import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/daily_record.dart';
import 'package:reflection_app/draft_store.dart';
import 'package:reflection_app/emotion_pages.dart';
import 'package:reflection_app/emotion_record.dart';
import 'package:reflection_app/emotion_store.dart';
import 'package:reflection_app/history_copy.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/practice_plan_store.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Раздельное хранение, граница суток, смена зоны и повтор записи',
    () async {
      final draft = FakeJournalChannel('draft')
        ..bytes = jsonEncode({
          'schemaVersion': 1,
          'id': 'old',
          'state': 'draft',
          'createdAt': '2025-01-02T03:04:00Z',
          'updatedAt': '2025-01-02T03:04:00Z',
          'exerciseVersion': 1,
          'answers': {'situation': 'Старая мысль'},
        });
      final plan = FakeJournalChannel('practice_plan');
      final native = FakeJournalChannel('emotions');
      final oldDraft = draft.bytes;
      final oldProgram = await const SecurePracticePlanStore().read();
      final store = SecureEmotionStore();
      expect(await store.list(), isEmpty);
      expect(native.writes, 0);

      final before = EmotionRecord(
        stamp: DailyStamp.start(DateTime(2026, 12, 1, 23, 59)),
        emotions: {Emotion.anxiety},
      );
      final after = EmotionRecord(
        stamp: DailyStamp.start(DateTime(2026, 12, 2)),
        emotions: {Emotion.calm},
      );
      final sameDay = EmotionRecord(
        stamp: DailyStamp.start(DateTime(2026, 12, 2, 0, 1)),
        emotions: {Emotion.unclear, Emotion.mixed},
        intensity: 4,
        context: EmotionContext.custom,
        customContext: 'Дорога домой',
        note: 'День был насыщенным.',
      );
      await Future.wait([store.save(before), SecureEmotionStore().save(after)]);
      native.failAfterWrite = true;
      await expectLater(store.save(sameDay), throwsA(isA<PlatformException>()));
      native.failAfterWrite = false;
      await store.save(sameDay);

      final reopened = await SecureEmotionStore().list();
      expect(reopened.first.intensity, 4);
      expect(reopened.first.contextLabel, 'Дорога домой');
      expect(reopened.first.note, 'День был насыщенным.');
      expect(reopened.map((entry) => entry.stamp.id), [
        sameDay.stamp.id,
        after.stamp.id,
        before.stamp.id,
      ]);
      expect(reopened.map((entry) => entry.stamp.day), [
        DateTime.utc(2026, 12, 2),
        DateTime.utc(2026, 12, 2),
        DateTime.utc(2026, 12, 1),
      ]);
      // Displaying an instant at another local offset can cross midnight.
      final inAnotherZone = reopened.first.stamp.createdAt.add(
        DateTime(2026, 12, 2).timeZoneOffset - const Duration(hours: 1),
      );
      expect(civilDay(inAnotherZone), DateTime.utc(2026, 12, 1));
      expect(reopened.first.stamp.day, DateTime.utc(2026, 12, 2));

      expect(
        (await const SecureDraftStore().read())?.situation,
        'Старая мысль',
      );
      expect(
        (await const SecurePracticePlanStore().read()).toJson(),
        oldProgram.toJson(),
      );
      expect(draft.bytes, oldDraft);
      expect(draft.writes + plan.writes, 0);
    },
  );

  test('Ошибка разбора скрывает содержимое и блокирует запись', () async {
    final native = FakeJournalChannel('emotions')..bytes = 'Секретная заметка';
    const store = SecureEmotionStore();
    await expectLater(
      store.remove('invalid'),
      throwsA(
        predicate(
          (Object error) =>
              error is FormatException &&
              !error.toString().contains('Секретная заметка'),
        ),
      ),
    );
    expect(native.bytes, 'Секретная заметка');
    native.bytes = '{"schemaVersion":2,"entries":[]}';
    await expectLater(store.list(), throwsFormatException);
    expect(native.writes, 0);
  });

  testWidgets('На 320 px и 200% эмоции можно сохранить, изменить и удалить', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final native = FakeJournalChannel('emotions');
    final drafts = MemoryDraftStore();

    Future<void> tap(String label) async {
      final target = find.text(label);
      if (target.evaluate().isEmpty) {
        await tester.scrollUntilVisible(target, 140);
      }
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> start() async {
      await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: drafts));
      await tester.pumpAndSettle();
    }

    await start();
    await tap(emotionAddLabel);
    await tap('Радость');
    await tap('Грусть');
    expect(tester.testTextInput.isVisible, isFalse);
    native.failBeforeWrite = true;
    await tap('Сохранить');
    expect(
      find.text('Не удалось сохранить запись. Попробуйте ещё раз.'),
      findsOneWidget,
    );
    native.failBeforeWrite = false;
    await tap('Сохранить');

    await tester.pumpWidget(const SizedBox.shrink());
    await start();
    await tapHomeTab(tester, 'Дневник');
    await tap(emotionHistoryTitle);
    await tap('Радость, Грусть');
    final original = (await const SecureEmotionStore().list()).single;
    await tap('Радость');
    await tap('Сохранить');
    final changed = (await const SecureEmotionStore().list()).single;
    expect(changed.emotions, {Emotion.sad});
    expect(changed.stamp.id, original.stamp.id);
    await tap('Грусть');
    await tap(HistoryCopy.delete);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(HistoryCopy.delete),
      ),
    );
    await tester.pumpAndSettle();
    expect(await const SecureEmotionStore().list(), isEmpty);
    expect(tester.takeException(), isNull);
  });
}
