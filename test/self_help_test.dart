import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/draft.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/practices.dart';
import 'package:reflection_app/screeners.dart';

import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

Future<void> tapLabel(WidgetTester tester, String label) async {
  final target = find.text(label);
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      180,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> startApp(WidgetTester tester, MemoryDraftStore store) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
  await tester.pumpAndSettle();
}

void main() {
  test(
    'Обе шкалы требуют полных ответов и корректно считают все 16 вариантов',
    () {
      for (final scale in Screener.values) {
        for (var a = 0; a < 4; a++) {
          for (var b = 0; b < 4; b++) {
            final score = scale.score([a, b]);
            expect(score, a + b);
            expect(
              scale.interpretation(score).startsWith('По этой шкале'),
              score >= 3,
            );
          }
        }
        for (final answers in [
          <int>[],
          [0],
          [-1, 3],
          [0, 4],
          [0, 1, 1],
        ]) {
          expect(() => scale.score(answers), throwsArgumentError);
        }
      }
    },
  );

  for (final scale in Screener.values) {
    testWidgets(
      '${scale.id}: правка ответа, результат без записи и целевая подборка',
      (tester) async {
        final store = MemoryDraftStore();
        await startApp(tester, store);
        await tapHomeTab(tester, 'Тесты');
        await tapLabel(tester, scale.title);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        await tapLabel(tester, 'Несколько дней');
        await tapLabel(tester, 'Далее');
        await tapLabel(tester, 'Предыдущий вопрос');
        await tapLabel(tester, 'Более недели');
        await tapLabel(tester, 'Далее');
        await tapLabel(tester, 'Несколько дней');
        await tapLabel(tester, 'Узнать результат');
        expect(find.text('3 из 6 баллов'), findsOneWidget);
        expect(await store.list(), isEmpty);
        await tapLabel(tester, 'Посмотреть подходящие практики');
        expect(find.text(scale.concern.label), findsOneWidget);
        expect(
          find.text(
            practices
                .firstWhere((p) => p.concerns.contains(scale.concern))
                .title,
          ),
          findsOneWidget,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Как прошли последние две недели?'), findsOneWidget);
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          2,
        );
      },
    );
  }

  testWidgets(
    'Сбой и повтор сохранения балла, чтение из истории после перезапуска',
    (tester) async {
      final store = MemoryDraftStore();
      await startApp(tester, store);
      await tapHomeTab(tester, 'Тесты');
      await tapLabel(tester, 'Тревога');
      await tapLabel(tester, 'Ни разу');
      await tapLabel(tester, 'Далее');
      await tapLabel(tester, 'Несколько дней');
      await tapLabel(tester, 'Узнать результат');
      const save = 'Сохранить балл на устройстве';
      final failedWrite = store.nextWrite = Completer<void>();
      await tapLabel(tester, save);
      failedWrite.completeError(StateError('disk'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Не удалось сохранить балл'), findsOneWidget);
      await tapLabel(tester, save);
      final record = (await store.list()).single;
      expect(record.answers, {'situation': 'Тревога', 'score': '1'});
      final restored = Draft.fromJson(record.toJson());
      expect(restored.activityId, 'GAD-2');
      await startApp(tester, store);
      await tapHomeTab(tester, 'Моё');
      await tapLabel(tester, HomeCopy.entries);
      await tapLabel(tester, 'Тревога');
      expect(find.text('1 из 6 баллов'), findsOneWidget);
      expect(find.text(save), findsNothing);
    },
  );

  testWidgets(
    'Практику можно возобновить на нужном шаге и увидеть заметку и отклик в истории',
    (tester) async {
      final store = MemoryDraftStore();
      await startApp(tester, store);
      final practice = practiceById('activation')!;
      await tapHomeTab(tester, 'Практики');
      await tapLabel(tester, Concern.mood.label);
      await tapLabel(tester, practice.title);
      await tapLabel(tester, 'Начать практику');
      await tapLabel(tester, 'Далее');
      const plan = 'После завтрака послушаю одну песню.';
      await tester.enterText(find.byType(EditableText), plan);
      await tester.pumpAndSettle();
      await startApp(tester, store);
      await tapHomeTab(tester, 'Моё');
      await tapLabel(tester, 'Продолжить практику');
      expect(find.text(practice.steps[1].question), findsOneWidget);
      expect(find.text(plan), findsOneWidget);
      await tapLabel(tester, 'Далее');
      await tapLabel(tester, 'Далее');
      await tapLabel(tester, 'Без перемен');
      await tapLabel(tester, 'Готово');
      expect((await store.list()).single.completed, isTrue);
      expect(await store.read(), isNull);
      await tapLabel(tester, 'Закрыть');
      await tapLabel(tester, HomeCopy.entries);
      await tapLabel(tester, practice.title);
      expect(find.text(plan), findsOneWidget);
      expect(find.text('Без перемен'), findsOneWidget);
      expect(find.text('Завершённая практика'), findsOneWidget);
    },
  );

  testWidgets(
    'Узкий экран с крупным текстом позволяет пройти практику без ввода',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 600);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store = MemoryDraftStore();
      await startApp(tester, store);
      await tapHomeTab(tester, 'Практики');
      await tapLabel(tester, Concern.criticism.label);
      final practice = practiceById('perspective')!;
      await tapLabel(tester, practice.title);
      await tapLabel(tester, 'Начать практику');
      for (var i = 1; i < practice.steps.length; i++) {
        await tapLabel(tester, 'Далее');
      }
      await tapLabel(tester, 'Готово');
      expect((await store.list()).single.completed, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Прошлый результат относится к той же шкале и предшествует открытой записи',
    (tester) async {
      final store = MemoryDraftStore();
      final now = DateTime.utc(2026, 11, 1);
      Draft sample(String id, int score, int day) {
        final json = Draft.start(
          id,
          activityId: id,
        ).withAnswer('score', '$score').complete().toJson();
        final when = now.add(Duration(days: day)).toIso8601String();
        return Draft.fromJson({
          ...json,
          'createdAt': when,
          'updatedAt': when,
          'answers': {'situation': '$id · $day', 'score': '$score'},
        });
      }

      for (final entry in [
        sample('PHQ-2', 2, 0),
        sample('GAD-2', 5, 1),
        sample('PHQ-2', 4, 2),
        sample('PHQ-2', 6, 3),
      ]) {
        await store.write(entry);
      }
      await startApp(tester, store);
      await tapHomeTab(tester, 'Моё');
      await tapLabel(tester, HomeCopy.entries);
      await tapLabel(tester, 'PHQ-2 · 2');
      expect(find.text('4 из 6 баллов'), findsOneWidget);
      expect(find.textContaining('2/6'), findsOneWidget);
      expect(find.textContaining('5/6'), findsNothing);
      expect(find.textContaining('6/6'), findsNothing);
    },
  );
  testWidgets(
    'Опросник и результат доступны на узком экране с крупными буквами',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final handle = tester.ensureSemantics();
      await startApp(tester, MemoryDraftStore());
      await tapHomeTab(tester, 'Тесты');
      await tapLabel(tester, 'Тревога');
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tapLabel(tester, 'Почти каждый день');
      await tapLabel(tester, 'Далее');
      await tapLabel(tester, 'Почти каждый день');
      await tapLabel(tester, 'Узнать результат');
      expect(find.text('6 из 6 баллов'), findsOneWidget);
      await tapLabel(tester, 'Посмотреть подходящие практики');
      expect(find.text(Concern.worry.label), findsOneWidget);
      handle.dispose();
      expect(tester.takeException(), isNull);
    },
  );
}
