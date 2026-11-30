import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/draft.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/practices.dart';
import 'package:reflection_app/screeners.dart';
import 'package:reflection_app/screening_pages.dart';

import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

const _shortScales = [Screener.anxiety, Screener.mood];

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
  test('Обе короткие шкалы требуют полных ответов и корректно считают 16 вариантов', () {
    for (final scale in _shortScales) {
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
  });

  for (final scale in _shortScales) {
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
        expect(find.byType(ScreeningList), findsOneWidget);
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          2,
        );
      },
    );
  }

  test('Полные шкалы используют свои диапазоны и пороги', () {
    final gad = Screener.generalizedAnxiety;
    expect(gad.score([0, 0, 0, 0, 0, 0, 0]), 0);
    expect(gad.score([3, 3, 3, 3, 3, 3, 3]), 21);
    final phq = Screener.depressiveSymptoms;
    expect(phq.score([0, 0, 0, 0, 0, 0, 0, 0]), 0);
    expect(phq.score([3, 3, 3, 3, 3, 3, 3, 3]), 24);
    for (final scale in [gad, phq]) {
      expect(scale.interpretation(9), contains('ниже скринингового порога'));
      expect(scale.interpretation(10), startsWith('По этой шкале'));
    }

    final who = Screener.wellBeing;
    expect(who.score([0, 0, 0, 0, 0]), 0);
    expect(who.score([5, 5, 5, 5, 5]), 100);
    expect(who.score([1, 2, 3, 3, 3]), 48);
    expect(who.score([1, 2, 3, 3, 4]), 52);
    expect(who.interpretation(48), contains('сниженное самочувствие'));
    expect(who.interpretation(52), isNot(contains('сниженное самочувствие')));
    expect(who.acceptsScore(50), isFalse);

    final rses = Screener.selfEsteem;
    expect(rses.score([0, 0, 3, 0, 3, 0, 0, 3, 3, 3]), 0);
    expect(rses.score([3, 3, 0, 3, 0, 3, 3, 0, 0, 0]), 30);
    expect(rses.score(List.filled(10, 3)), 15);

    for (final scale in Screener.values) {
      expect(() => scale.score([]), throwsArgumentError);
      expect(
        () => scale.score(
          List.filled(scale.questions.length, scale.options.length),
        ),
        throwsArgumentError,
      );
      expect(scale.acceptsScore(scale.maxScore), isTrue);
      expect(scale.acceptsScore(scale.maxScore + 1), isFalse);
    }
  });

  testWidgets(
    'Новые карточки и WHO-5 работают с крупным шрифтом, результат открывается из истории',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final store = MemoryDraftStore();
      await store.write(
        Draft.start(
          'Самочувствие',
          activityId: 'WHO-5',
        ).withAnswer('score', '52').complete(),
      );
      await startApp(tester, store);
      await tapHomeTab(tester, 'Тесты');
      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        semantics.dispose();
      }
      final scale = Screener.wellBeing;
      await tapLabel(tester, scale.title);
      expect(find.text('Вопрос 1 из 5'), findsOneWidget);
      for (var index = 0; index < scale.questions.length; index++) {
        await tapLabel(tester, 'Всё время');
        await tapLabel(
          tester,
          index == scale.questions.length - 1 ? 'Узнать результат' : 'Далее',
        );
      }
      expect(find.text('100 из 100 баллов'), findsOneWidget);
      expect(find.textContaining('52/100'), findsOneWidget);
      await tapLabel(tester, 'Сохранить балл на устройстве');
      expect((await store.list()).first.answers, {
        'situation': 'Самочувствие',
        'score': '100',
      });

      await startApp(tester, store);
      await tapHomeTab(tester, 'Моё');
      await tapLabel(tester, HomeCopy.entries);
      final savedResult = find.textContaining('WHO-5 · 100/100');
      await tester.ensureVisible(savedResult);
      await tester.tap(savedResult);
      await tester.pumpAndSettle();
      expect(find.text('100 из 100 баллов'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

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
