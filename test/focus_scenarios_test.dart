import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/draft.dart';
import 'package:reflection_app/draft_store.dart';
import 'package:reflection_app/focus_scenario_pages.dart';
import 'package:reflection_app/focus_scenarios.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/practice_plan.dart';
import 'package:reflection_app/practice_plan_store.dart';
import 'package:reflection_app/theme.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(fakeDailyJournals);

  for (final id in ScenarioId.values) {
    final scenario = focusScenarios[id]!;
    testWidgets('${scenario.title}: можно пройти мысленно на узком экране', (
      tester,
    ) async {
      _narrow(tester);
      final store = MemoryDraftStore();
      await tester.pumpWidget(
        MaterialApp(
          theme: fieldTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => FocusScenarioPage(store: store, id: id),
                  ),
                ),
                child: const Text('Открыть'),
              ),
            ),
          ),
        ),
      );
      await _tap(tester, 'Открыть');
      for (final (index, stage) in scenario.stages.indexed) {
        await _show(tester, find.text(stage.title));
        expect(find.text(stage.title).hitTestable(), findsOneWidget);
        await _tap(
          tester,
          index == scenario.stages.length - 1 ? 'Завершить' : 'Дальше',
        );
      }
      expect(find.text('Открыть'), findsOneWidget);
      expect(await store.list(), isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Контакт: шаг переживает перезапуск, итог обновляет запись', (
    tester,
  ) async {
    _narrow(tester);
    final legacy = Draft.start('Старая запись дневника');
    var saved = jsonEncode(legacy.toJson());
    var fail = true;
    const channel = MethodChannel('dev.local.reflection_app/draft');
    _mock(channel, (call) async {
      if (call.method == 'read') return saved;
      expect(call.method, 'write');
      saved = call.arguments as String;
      if (fail) {
        fail = false;
        throw PlatformException(code: 'write_failed');
      }
      return null;
    });
    const store = SecureDraftStore();
    await _launch(tester, store);
    await openMomentHelp(tester);
    await _tap(tester, 'Ещё темы');
    await _tap(tester, 'Одиночество');
    await _tap(tester, 'Хочу понять, какого общения мне не хватает');
    await _tap(tester, 'Сделать что-то вместе');
    await _tap(tester, 'Дальше');
    await _show(tester, find.text(contactExamples['together']!));
    expect(find.text(contactExamples['together']!), findsOneWidget);
    await _enter(tester, 'step', 'Позову друга на прогулку.');
    await _tap(tester, 'Сохранить шаг');
    await _show(tester, find.text('Не удалось сохранить. Попробуйте ещё раз.'));
    final first = (await store.list()).firstWhere(awaitsScenarioResult);
    await _tap(tester, 'Повторить сохранение');
    expect(await store.list(), hasLength(2));

    await _launch(tester, store);
    await _tap(tester, 'Добавить итог');
    await _show(tester, find.text('Позову друга на прогулку.'));
    expect(find.text('Позову друга на прогулку.'), findsOneWidget);
    await _tap(tester, 'Да');
    await _tap(tester, 'Контакт пока не состоялся');
    await _tap(tester, 'Сохранить итог');

    await _launch(tester, store);
    expect(find.text('Добавить итог'), findsNothing);
    final entries = await store.list();
    expect(entries, hasLength(2));
    final result = entries.singleWhere((entry) => entry.id == first.id);
    expect(result.answer('tried'), 'yes');
    expect(result.answer('closeness'), 'no_contact');
    expect(result.answer('need'), 'together');
    expect(result.answer('step'), 'Позову друга на прогулку.');
    expect((await store.read())?.toJson(), legacy.toJson());
    await tapHomeTab(tester, 'Дневник');
    await _tap(tester, HomeCopy.entries);
    await _tap(tester, focusScenarios[ScenarioId.contact]!.title);
    expect(find.text('Изменить итог'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('В эксперименте прогноз виден рядом с итогом', (tester) async {
    final store = MemoryDraftStore();
    await _launch(tester, store);
    await openMomentHelp(tester);
    await _tap(tester, 'Ещё темы');
    await _tap(tester, 'Самокритика');
    await _tap(tester, 'Не могу закончить дело, всё ещё его улучшаю');
    await _enter(tester, 'task', 'Отправить письмо.');
    await _enter(tester, 'standard', 'Перечитать один раз.');
    await _enter(tester, 'prediction', 'Решат, что я торопился.');
    await _tap(tester, 'Сохранить шаг');
    await _tap(tester, 'Добавить итог');
    await _show(tester, find.text('Решат, что я торопился.'));
    await _choose(tester, 'result', 'Пока неизвестно');
    await _tap(tester, 'Сохранить итог');
    final entry = (await store.list()).single;
    expect(entry.answer('prediction'), 'Решат, что я торопился.');
    expect(entry.answer('result'), 'unknown');
    expect(awaitsScenarioResult(entry), isFalse);
  });

  testWidgets('Фраза для паузы открывается с главной после сохранения', (
    tester,
  ) async {
    final store = MemoryDraftStore();
    await _launch(tester, store);
    await _tap(tester, 'Помощь в моменте');
    await _tap(tester, 'Раздражён сейчас');
    expect(find.text(pausePhrases.values.first), findsOneWidget);
    await _tap(tester, 'Хочу разобраться после');
    await _enter(tester, 'signal', 'Напрягаются плечи.');
    await _tap(tester, 'Дальше');
    await _enter(tester, 'own_phrase', 'Давай вернёмся к этому после обеда.');
    await _tap(tester, 'Сохранить');
    await _tap(tester, 'Закрыть');
    expect(find.text('Давай вернёмся к этому после обеда.'), findsOneWidget);
    await _launch(tester, store);
    await openMomentHelp(tester);
    await _tap(tester, 'Раздражён сейчас');
    expect(find.text('Давай вернёмся к этому после обеда.'), findsOneWidget);
    expect(find.text('Напрягаются плечи.'), findsOneWidget);
  });

  testWidgets('Один пример для трудного дня можно выбрать повторно', (
    tester,
  ) async {
    final store = MemoryDraftStore();
    final id = ScenarioId.strengths.activityId;
    for (final example in ['Выслушал ответ.', 'Попросил помощи.']) {
      await store.write(
        Draft.start(
          'Сохранённый пример',
          activityId: id,
        ).withAnswer('deed', example).complete(),
      );
    }
    await _launch(tester, store);
    await openMomentHelp(tester);
    await _tap(tester, 'Ещё темы');
    await _tap(tester, 'Самокритика');
    await _tap(tester, 'Помню промахи и обесцениваю свои усилия');
    await _tap(tester, 'Мои примеры');
    await _tapFinder(tester, find.text('Выбрать этот пример').first);
    expect(find.text('Пример на трудный день'), findsOneWidget);
    expect(find.text('Выслушал ответ.'), findsOneWidget);
    final first = (await store.list()).singleWhere(
      (entry) => entry.answer(rememberedAtKey).isNotEmpty,
    );
    await _tap(tester, 'Выбрать этот пример');
    expect(find.text('Пример на трудный день'), findsOneWidget);
    expect(find.text('Выбрать этот пример'), findsOneWidget);
    final newest = (await store.list()).first;
    expect(newest.id, isNot(first.id));
    expect(newest.answer(rememberedAtKey), isNotEmpty);
    expect(
      find.text('Не удалось сохранить. Попробуйте ещё раз.'),
      findsNothing,
    );
  });

  testWidgets('Перенос занятия уважает отмену и синхронизирует напоминание', (
    tester,
  ) async {
    _narrow(tester);
    final store = MemoryDraftStore();
    final today = DateTime.now();
    final nextDay = planDate(planDay(today, 1));
    final movedTo = planDate(planDay(today, 2));
    final oldPlan = PracticePlan(
      id: 1,
      topic: PlanTopic.worry,
      goal: 'Прежняя цель',
      step: 'Прежний шаг',
      shortStep: 'Короткий шаг',
      startsOn: planDate(today),
      schedule: PracticeSchedule(PlanRhythm.daily, const [], ''),
    );
    final oldProgram = PracticeProgram(
      dismissed: true,
      active: oldPlan,
      completions: {
        1: {planDate(today)},
      },
      calendar: PracticeCalendar(
        moves: {nextDay: movedTo},
        reminder: PracticeReminder(movedTo, 720),
      ),
    );
    var saved = jsonEncode(oldProgram.toJson());
    var writes = 0;
    _mock(const MethodChannel('dev.local.reflection_app/practice_plan'), (
      call,
    ) async {
      if (call.method == 'read') return saved;
      expect(call.method, 'write');
      writes++;
      saved = call.arguments as String;
      return null;
    });
    final reminders = <Object?>[];
    _mock(const MethodChannel('dev.local.reflection_app/practice_reminders'), (
      call,
    ) async {
      expect(call.method, 'sync');
      reminders.add(call.arguments);
      return null;
    });

    const planStore = SecurePracticePlanStore();
    await _launch(tester, store, planStore: planStore);
    expect(reminders.last, oldProgram.calendar.reminder!.toJson());
    await openMomentHelp(tester);
    await _tap(tester, 'Ещё темы');
    await _tap(tester, 'Апатия');
    await _tap(tester, 'Хочу понять, что дают привычные дела');
    await _enter(tester, 'activity', 'Полить цветы');
    await _tap(tester, 'Дальше');
    await _choose(tester, 'pleasure', 'Почти ничего');
    await _choose(tester, 'mastery', 'Заметно');
    await _choose(tester, 'effort', 'Мало');
    await _tap(tester, 'Сохранить');
    await _tap(tester, 'Мои наблюдения');
    await _tap(tester, 'Перенести в личный план');
    expect(find.text('Заменить текущий план?'), findsOneWidget);
    await _tap(tester, 'Оставить текущий');
    expect(writes, 0);
    expect((await planStore.read()).toJson(), oldProgram.toJson());
    expect(reminders.last, oldProgram.calendar.reminder!.toJson());

    await _tap(tester, 'Перенести в личный план');
    await _tap(tester, 'Настроить новый');
    expect(find.text('Полить цветы'), findsOneWidget);
    await _tap(tester, 'Сохранить план');
    expect(writes, 1);
    final updated = await planStore.read();
    expect(updated.active?.step, 'Полить цветы');
    expect(updated.completions, oldProgram.completions);
    expect(updated.calendar.reminder, isNull);
    expect(reminders.last, isNull);
    final observation = (await store.list()).single;
    expect(observation.answer('pleasure'), 'none');
    expect(observation.answer('mastery'), 'much');
    expect(observation.answer('effort'), 'low');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

void _narrow(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 640);
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void _mock(MethodChannel channel, Future<Object?> Function(MethodCall) handle) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, handle);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

class _EmptyPlanStore implements PracticePlanStore {
  const _EmptyPlanStore();

  @override
  Future<PracticeProgram> read() async => const PracticeProgram.empty();

  @override
  Future<PracticeProgram> update(
    PracticeProgram Function(PracticeProgram) change,
  ) async => change(await read());
}

Future<void> _launch(
  WidgetTester tester,
  DraftStore store, {
  PracticePlanStore planStore = const _EmptyPlanStore(),
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    FieldApp(name: 'Поле зрения', store: store, planStore: planStore),
  );
  await tester.pumpAndSettle();
}

Future<void> _show(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      140,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> _tapFinder(WidgetTester tester, Finder target) async {
  await _show(tester, target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) =>
    _tapFinder(tester, find.text(label));

Future<void> _enter(WidgetTester tester, String key, String value) async {
  final field = find.byKey(ValueKey(key));
  await _show(tester, field);
  await tester.enterText(field, value);
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String key, String label) async {
  final group = find.byKey(ValueKey(key));
  await _show(tester, group);
  await _tapFinder(
    tester,
    find.descendant(of: group, matching: find.text(label)),
  );
}
