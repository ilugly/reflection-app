import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/practice_plan.dart';
import 'package:reflection_app/practice_plan_store.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(fakeDailyJournals);

  const planChannel = MethodChannel('dev.local.reflection_app/practice_plan');
  const reminderChannel = MethodChannel(
    'dev.local.reflection_app/practice_reminders',
  );
  const diaryChannel = MethodChannel('dev.local.reflection_app/draft');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const store = SecurePracticePlanStore();
  String? saved;
  var writes = 0;
  var failAfterWrite = false;

  setUp(() {
    saved = null;
    writes = 0;
    failAfterWrite = false;
    messenger.setMockMethodCallHandler(planChannel, (call) async {
      switch (call.method) {
        case 'read':
          return saved;
        case 'write':
          writes++;
          saved = call.arguments as String;
          if (failAfterWrite) {
            failAfterWrite = false;
            throw PlatformException(code: 'write_failed');
          }
          return null;
        default:
          throw MissingPluginException(call.method);
      }
    });
    messenger.setMockMethodCallHandler(reminderChannel, (_) async => null);
    messenger.setMockMethodCallHandler(diaryChannel, (call) async {
      expect(call.method, 'read');
      return jsonEncode({
        'schemaVersion': 1,
        'exerciseVersion': 1,
        'id': 'fixture-v1',
        'state': 'draft',
        'createdAt': '2026-11-25T15:10:00.000Z',
        'updatedAt': '2026-11-25T15:11:00.000Z',
        'answers': {'situation': 'Старая запись дневника.'},
      });
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(planChannel, null);
    messenger.setMockMethodCallHandler(diaryChannel, null);
    messenger.setMockMethodCallHandler(reminderChannel, null);
  });

  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label);
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(target, 180);
    }
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('Пропуск, два направления и отметка переживают новый запуск', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> launch() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const FieldApp(name: 'Поле зрения'));
      await tester.pumpAndSettle();
    }

    await launch();
    expect(find.text('Помощь в моменте').hitTestable(), findsOneWidget);
    await tapHomeTab(tester, 'Прогресс');
    await tap(tester, 'Настроить личный план');
    await tap(tester, 'Пока не знаю');
    await tap(tester, 'Пропустить');
    await launch();
    expect((await store.read()).dismissed, isTrue);
    expect(find.text('Настроить личный план'), findsNothing);

    await tapHomeTab(tester, 'Дневник');
    await tap(tester, 'Продолжить запись');
    expect(find.text('Старая запись дневника.'), findsOneWidget);
    await tester.tap(find.byTooltip('В раздел «Дневник»'));
    await tester.pumpAndSettle();

    await tapHomeTab(tester, 'Прогресс');
    await tap(tester, 'Настроить личный план');
    await tap(tester, 'Мало сил и интереса');
    await tap(tester, 'Чаще выходить на воздух');
    expect(find.text('Вернуть одно занятие'), findsOneWidget);
    await tap(tester, 'Выбрать расписание');
    await tap(tester, 'Ежедневно');
    await tester.enterText(find.byType(TextField), 'После обеда');
    await tap(tester, 'Сохранить план');
    await tapHomeTab(tester, 'Сегодня');
    expect(findHomeTab('Сегодня').hitTestable(), findsOneWidget);
    expect(find.text('После обеда'), findsOneWidget);
    expect(find.text('Помощь в моменте').hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.text('Начать'));
    await tester.pumpAndSettle();
    expect(find.text('Начать').hitTestable(), findsOneWidget);
    await tap(tester, 'Начать');
    await tap(tester, 'Короткий вариант');
    expect(find.text('Провести минуту у открытого окна.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, 'Уже сделал');

    await launch();
    expect(find.text('Шаг выполнен'), findsOneWidget);
    await tapHomeTab(tester, 'Прогресс');
    await tap(tester, 'Изменить тему или цель');
    await tap(tester, 'Тревога и беспокойство');
    await tap(tester, 'Принять отложенное решение');
    expect(find.text('Разобрать одну проблему'), findsOneWidget);
    await tap(tester, 'Выбрать расписание');
    await tap(tester, 'Сохранить план');
    await tapHomeTab(tester, 'Сегодня');
    expect(find.text('Уже сделал'), findsOneWidget);
    final data = await store.read();
    expect(data.active?.topic, PlanTopic.worry);
    expect(data.completions.keys, [1]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Выбранные дни доступны на ширине 320 и тексте 200%', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      FieldApp(name: 'Поле зрения', store: MemoryDraftStore()),
    );
    await tester.pumpAndSettle();

    await tapHomeTab(tester, 'Прогресс');
    await tap(tester, 'Настроить личный план');
    await tap(tester, 'Мало сил и интереса');
    await tap(tester, 'Чаще выходить на воздух');
    await tap(tester, 'Попробовать');
    await tap(tester, 'Уже сделал');
    await tap(tester, 'По выбранным дням');
    await tap(tester, 'Пн');
    await tap(tester, 'Сохранить план');
    await tapHomeTab(tester, 'Сегодня');
    expect(find.text('Шаг выполнен'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final data = await store.read();
    expect(data.active?.schedule.weekdays, {DateTime.monday});
    expect(data.completions.values.single, {planDate(DateTime.now())});
    await tester.pumpWidget(const SizedBox());
  });

  final today = DateTime(2026, 11, 30);
  final tomorrow = DateTime(2026, 12, 1);
  final plan = PracticePlan(
    id: 1,
    topic: PlanTopic.mood,
    goal: 'Чаще выходить на воздух',
    step: 'Выйти на две минуты',
    shortStep: 'Подойти к окну',
    startsOn: planDate(today),
    schedule: PracticeSchedule(PlanRhythm.daily, [], 'После обеда'),
  );

  test('Расписание меняется с завтрашнего дня', () {
    final updated = plan.reschedule(
      PracticeSchedule(PlanRhythm.selectedDays, [DateTime.monday], 'Утром'),
      today,
    );
    expect(updated.includes(today), isTrue);
    expect(updated.scheduleOn(today)?.moment, 'После обеда');
    expect(updated.includes(tomorrow), isFalse);
    expect(updated.scheduleOn(tomorrow)?.moment, 'Утром');
  });

  test(
    'Одновременная отметка и повтор после ошибки дают одну запись',
    () async {
      await store.update((program) => program.withPlan(plan));
      failAfterWrite = true;
      Future<PracticeProgram> mark() => const SecurePracticePlanStore().update(
        (p) => p.complete(plan.id, today),
      );
      final failed = expectLater(mark(), throwsA(isA<PlatformException>()));
      await Future.wait([mark(), mark(), failed]);
      expect(writes, 2);
      final restored = await const SecurePracticePlanStore().read();
      expect(restored.completed(plan, today), isTrue);
      expect(restored.completions[plan.id], {planDate(today)});
    },
  );

  test('Нечитаемый снимок сохраняется при попытке обновления', () async {
    saved = '{"schemaVersion":2,"active":{}}';
    await expectLater(
      store.update((program) => program.withPlan(plan)),
      throwsFormatException,
    );
    expect(writes, 0);
    expect(saved, '{"schemaVersion":2,"active":{}}');
  });
}
