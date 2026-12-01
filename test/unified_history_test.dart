import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/daily_record.dart';
import 'package:reflection_app/draft.dart';
import 'package:reflection_app/emotion_record.dart';
import 'package:reflection_app/emotion_store.dart';
import 'package:reflection_app/history_copy.dart';
import 'package:reflection_app/journal_history.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/practices.dart';
import 'package:reflection_app/screeners.dart';
import 'package:reflection_app/self_care_record.dart';
import 'package:reflection_app/self_care_store.dart';
import 'package:reflection_app/weekly_journal_count.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

Draft legacyEntry(DateTime at, {String? activityId, String? id}) =>
    Draft.fromJson({
      'schemaVersion': activityId == null ? 1 : 2,
      'id': id ?? 'legacy-${at.microsecondsSinceEpoch}',
      'state': 'completed',
      'createdAt': at.toUtc().toIso8601String(),
      'updatedAt': at.toUtc().toIso8601String(),
      'exerciseVersion': 1,
      'answers': {'situation': 'Мысль'},
      'activityId': ?activityId,
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'История сортирует типы и считает последние семь календарных дней',
    () async {
      FakeJournalChannel('emotions');
      final nativeCare = FakeJournalChannel('self_care');
      final drafts = MemoryDraftStore();
      const emotions = SecureEmotionStore();
      const care = SecureCareStore();
      final now = DateTime(2026, 12, 4, 0, 5);
      final oldDay = DateTime(2026, 11, 27, 23, 59);
      final firstDay = DateTime(2026, 11, 28);
      final thought = legacyEntry(oldDay);
      final screening = legacyEntry(firstDay, activityId: Screener.anxiety.id);
      final practice = legacyEntry(
        DateTime(2026, 12, 1),
        activityId: practices.first.id,
      );
      await drafts.write(thought);
      await drafts.write(screening);
      await drafts.write(practice);
      await emotions.save(
        EmotionRecord(
          stamp: DailyStamp.start(DateTime(2026, 12, 3, 23, 59)),
          emotions: {Emotion.calm},
        ),
      );
      final entry = CareRecord(
        stamp: DailyStamp.start(now),
        categoryId: CareAction.hobby.id,
      );
      await care.save(entry);
      final history = JournalHistory(
        drafts: drafts,
        emotions: emotions,
        care: care,
      );

      final data = await history.read();
      expect(data.entries.map((entry) => entry.type), [
        JournalType.care,
        JournalType.emotion,
        JournalType.practice,
        JournalType.screening,
        JournalType.thought,
      ]);
      expect(
        data.filter(JournalType.all, JournalPeriod.week, now),
        hasLength(4),
      );
      expect(
        data.filter(JournalType.screening, JournalPeriod.week, now).single.id,
        screening.id,
      );
      expect(
        data.filter(JournalType.care, JournalPeriod.today, now).single.id,
        entry.stamp.id,
      );
      expect(
        data.filter(JournalType.emotion, JournalPeriod.today, now),
        isEmpty,
      );
      expect(
        data.filter(JournalType.thought, JournalPeriod.month, now).single.id,
        thought.id,
      );

      nativeCare.failRead = true;
      final partial = await history.read();
      expect(partial.hasReadError, isTrue);
      expect(partial.entries, hasLength(4));
      nativeCare.failRead = false;
      expect((await history.read()).entries, hasLength(5));
    },
  );

  testWidgets('Фильтры и правка в общей истории на 320 px и 200%', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    FakeJournalChannel('emotions');
    FakeJournalChannel('self_care');
    const emotions = SecureEmotionStore();
    const care = SecureCareStore();
    final drafts = MemoryDraftStore();
    await drafts.write(
      legacyEntry(DateTime.now().subtract(const Duration(days: 10))),
    );
    final emotion = EmotionRecord(
      stamp: DailyStamp.start(DateTime.now()),
      emotions: {Emotion.calm, Emotion.mixed},
    );
    await emotions.save(emotion);
    final careEntry = CareRecord(
      stamp: DailyStamp.start(DateTime.now()),
      categoryId: CareAction.hobby.id,
    );
    await care.save(careEntry);

    Future<void> tap(Finder target) async {
      if (target.evaluate().isEmpty) {
        await tester.scrollUntilVisible(target, 140);
      }
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> select(String tooltip, String label) async {
      await tap(find.byTooltip(tooltip));
      await tap(
        find.descendant(
          of: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
          matching: find.text(label),
        ),
      );
    }

    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: drafts));
    await tester.pumpAndSettle();
    await tapHomeTab(tester, 'Прогресс');
    final count = find.byType(WeeklyJournalCount);
    expect(
      find.descendant(of: count, matching: find.text('2')),
      findsOneWidget,
    );
    await tapHomeTab(tester, 'Дневник');
    await tap(find.text(HomeCopy.entries));
    await select('Тип записи', 'Мысли');
    await select('Период', 'За сегодня');
    expect(find.text('За выбранный период и тип записей нет.'), findsOneWidget);
    await select('Тип записи', 'Эмоции');
    await tap(find.text(emotion.title));
    await tap(find.text('Спокойствие'));
    await tap(find.text('Сохранить'));
    expect((await emotions.list()).single.emotions, {Emotion.mixed});
    expect((await emotions.list()).single.stamp.id, emotion.stamp.id);
    await tap(find.text('Смешанное состояние'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await select('Тип записи', 'Забота о себе');
    await tap(find.byTooltip(HistoryCopy.delete));
    await tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(HistoryCopy.delete),
      ),
    );
    expect((await care.read()).entries, isEmpty);
    expect((await drafts.list()).single.situation, 'Мысль');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Исправление старого результата требует заново ответить и подтвердить',
    (tester) async {
      FakeJournalChannel('emotions');
      FakeJournalChannel('self_care');
      final drafts = MemoryDraftStore();
      final scale = Screener.anxiety;
      final saved = legacyEntry(
        DateTime.now(),
        activityId: scale.id,
      ).withSituation(scale.title).withAnswer('score', '1');
      await drafts.write(saved);

      Future<void> tap(String label) async {
        final target = find.text(label);
        if (target.evaluate().isEmpty) {
          await tester.scrollUntilVisible(target, 150);
        }
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: drafts));
      await tester.pumpAndSettle();
      await tapHomeTab(tester, 'Дневник');
      await tap(HomeCopy.entries);
      await tap(scale.title);
      await tap('Исправить результат');
      expect((await drafts.list()).single.answer('score'), '1');
      await tap(scale.options.last);
      await tap('Далее');
      await tap(scale.options.last);
      await tap('Узнать результат');
      expect((await drafts.list()).single.answer('score'), '1');
      await tap('Заменить сохранённый результат');
      final updated = (await drafts.list()).single;
      expect(updated.answer('score'), '6');
      expect(updated.id, saved.id);
      expect(updated.createdAt, saved.createdAt);
      expect(find.textContaining('GAD-2 · 6/6'), findsOneWidget);
    },
  );
}
