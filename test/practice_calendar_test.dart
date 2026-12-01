import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/practice_plan.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

PracticePlan makePlan(
  DateTime start,
  PlanRhythm rhythm, [
  List<int> days = const [],
]) => PracticePlan(
  id: 1,
  topic: PlanTopic.mood,
  goal: 'Вернуться к прогулкам',
  step: 'Погулять две минуты',
  shortStep: 'Подойти к окну',
  startsOn: planDate(start),
  schedule: PracticeSchedule(rhythm, days, ''),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(fakeDailyJournals);

  final monday = DateTime.utc(2026, 11, 30);
  final tuesday = planDay(monday, 1);
  final wednesday = planDay(monday, 2);
  final thursday = planDay(monday, 3);
  final friday = planDay(monday, 4);

  test('Записи v1 читаются, незапланированная попытка остаётся отдельной', () {
    final plan = makePlan(monday, PlanRhythm.selectedDays, [DateTime.tuesday]);
    final original = {
      'schemaVersion': 1,
      'dismissed': true,
      'active': plan.toJson(),
      'completions': {
        '1': [planDate(monday)],
        '8': ['2026-11-01'],
      },
    };
    final fromOld = PracticeProgram.fromJson(original);
    expect(fromOld.day(monday, monday).spontaneous, isTrue);
    expect(fromOld.day(tuesday, monday).status, PracticeDayStatus.upcoming);
    final updated = fromOld.setMark(tuesday, PracticeDayStatus.skipped);
    final reloaded = PracticeProgram.fromJson(
      jsonDecode(jsonEncode(updated.toJson())),
    );
    expect(reloaded.completions, fromOld.completions);
    expect(reloaded.day(tuesday, tuesday).status, PracticeDayStatus.skipped);
    expect(reloaded.day(tuesday, tuesday).planned, isTrue);
  });

  test('Повторный перенос и смена расписания оставляют один слот на дате', () {
    final plan = makePlan(monday, PlanRhythm.selectedDays, [DateTime.tuesday]);
    final original = const PracticeProgram.empty().withPlan(plan);
    final moved = original
        .move(tuesday, wednesday, monday)
        .move(wednesday, friday, monday)
        .move(friday, thursday, monday)
        .withPlan(
          plan.reschedule(PracticeSchedule(PlanRhythm.daily, [], ''), tuesday),
        );
    final reloaded = PracticeProgram.fromJson(
      jsonDecode(jsonEncode(moved.toJson())),
    );
    expect(reloaded.calendar.moves, {planDate(tuesday): planDate(thursday)});
    expect(reloaded.day(tuesday, friday).status, PracticeDayStatus.moved);
    expect(
      reloaded.day(thursday, wednesday).status,
      PracticeDayStatus.upcoming,
    );
    final marked = reloaded.complete(plan.id, thursday);
    expect(marked.day(thursday, thursday).planned, isTrue);
    expect(marked.complete(plan.id, thursday), same(marked));
    expect(marked.completions[plan.id], {planDate(thursday)});
    expect(reloaded.move(thursday, tuesday, monday).calendar.moves, isEmpty);
  });

  test('Пауза и её возобновление сохраняют историю и отменяют напоминание', () {
    final plan = makePlan(monday, PlanRhythm.daily);
    final original = const PracticeProgram.empty()
        .withPlan(plan)
        .complete(plan.id, monday)
        .setReminder(PracticeReminder(planDate(wednesday), 620), monday);
    final paused = original.setPaused(tuesday, true);
    expect(paused.calendar.reminder, isNull);
    expect(paused.day(wednesday, wednesday).status, PracticeDayStatus.paused);
    expect(paused.day(wednesday, wednesday).planned, isFalse);
    final resumed = paused.setPaused(thursday, false);
    expect(resumed.day(monday, thursday).status, PracticeDayStatus.done);
    expect(resumed.day(wednesday, thursday).status, PracticeDayStatus.paused);
    expect(resumed.day(thursday, thursday).status, PracticeDayStatus.unmarked);
    expect(resumed.setPaused(thursday, true).calendar.pauses, {
      planDate(tuesday): null,
    });
  });

  test(
    'Календарный ключ переносится между часовыми поясами без сдвига дня',
    () {
      final local = DateTime(2026, 3, 29, 0, 1);
      final before = planDay(local, -1);
      final next = planDay(local, 1);
      final plan = makePlan(before, PlanRhythm.daily);
      final program = const PracticeProgram.empty()
          .withPlan(plan)
          .complete(plan.id, before);
      expect(planDate(before), '2026-03-28');
      expect(planDate(next), '2026-03-30');
      expect(program.day(before, local).status, PracticeDayStatus.done);
      expect(program.day(local, before).status, PracticeDayStatus.upcoming);
      expect(program.day(local, local).status, PracticeDayStatus.unmarked);
      expect(() => parsePlanDate('2026-02-30'), throwsFormatException);
    },
  );

  testWidgets(
    'Календарь на узком экране правит вчерашнюю отметку и отменяет напоминание',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      const planChannel = MethodChannel(
        'dev.local.reflection_app/practice_plan',
      );
      const reminderChannel = MethodChannel(
        'dev.local.reflection_app/practice_reminders',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final now = DateTime.now();
      final yesterday = planDay(now, -1);
      final tomorrow = planDay(now, 1);
      final plan = makePlan(yesterday, PlanRhythm.daily);
      var saved = jsonEncode(
        const PracticeProgram.empty().withPlan(plan).toJson(),
      );
      var permissionRequests = 0;
      Map<Object?, Object?>? reminder;
      messenger.setMockMethodCallHandler(planChannel, (call) async {
        if (call.method == 'read') return saved;
        expect(call.method, 'write');
        saved = call.arguments as String;
        return null;
      });
      messenger.setMockMethodCallHandler(reminderChannel, (call) async {
        if (call.method == 'permission') {
          permissionRequests++;
          return true;
        }
        expect(call.method, 'sync');
        reminder = call.arguments as Map<Object?, Object?>?;
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(planChannel, null);
        messenger.setMockMethodCallHandler(reminderChannel, null);
      });

      Future<void> tap(String label) async {
        final target = find.text(label);
        if (target.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            target,
            160,
            scrollable: find.byType(Scrollable).last,
          );
        }
        await tester.ensureVisible(target.last);
        await tester.pumpAndSettle();
        await tester.tap(target.last);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(
        FieldApp(name: 'Поле зрения', store: MemoryDraftStore()),
      );
      await tester.pumpAndSettle();
      expect(permissionRequests, 0);
      await tapHomeTab(tester, 'Прогресс');
      await tap('Календарь практики');
      await tap('28 дней');
      expect(find.text('Выполнено 0 из 2'), findsOneWidget);
      await tap(DateFormat.MMMMEEEEd('ru').format(yesterday));
      await tap('Отметить пропуск');
      expect(find.text('Пропущено'), findsOneWidget);
      await tap('Отметить выполненным');
      expect(find.text('Выполнено'), findsOneWidget);
      await tap('Убрать отметку');
      expect(find.text('Без отметки'), findsOneWidget);
      await tap('К дням календаря');
      await tap('Предстоящие');
      await tap(DateFormat.MMMMEEEEd('ru').format(tomorrow));
      await tap('Напомнить');
      expect(permissionRequests, 0);
      final dialog = find.byType(TimePickerDialog);
      await tester.tap(
        find.descendant(of: dialog, matching: find.byType(TextButton)).last,
      );
      await tester.pumpAndSettle();
      expect(permissionRequests, 1);
      expect(reminder, {'date': planDate(tomorrow), 'minutes': 1080});
      await tap('Отменить напоминание');
      expect(reminder, isNull);
      expect(
        PracticeProgram.fromJson(jsonDecode(saved)).calendar.reminder,
        isNull,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
