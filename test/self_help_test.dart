import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/draft.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/practices.dart';
import 'package:reflection_app/screeners.dart';
import 'package:reflection_app/screening_pages.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

const _shortScales = [Screener.anxiety, Screener.mood];
const _fullScales = [Screener.depression, Screener.generalizedAnxiety];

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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(fakeDailyJournals);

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

  for (final scale in _fullScales) {
    testWidgets(
      '${scale.id}: правка ответа, результат без записи и целевая подборка',
      (tester) async {
        final store = MemoryDraftStore();
        await startApp(tester, store);
        await openQuestionnaires(tester);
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
        for (var index = 2; index < scale.questions.length; index++) {
          await tapLabel(tester, 'Далее');
          await tapLabel(tester, 'Ни разу');
        }
        if (scale == Screener.depression) {
          await tapLabel(tester, 'Далее');
        }
        await tapLabel(tester, 'Узнать результат');
        expect(find.text('3 из ${scale.maxScore} баллов'), findsOneWidget);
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
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          3,
        );
      },
    );
  }

  test('Полные шкалы используют свои диапазоны и пороги', () {
    final gad = Screener.generalizedAnxiety;
    expect(gad.score([0, 0, 0, 0, 0, 0, 0]), 0);
    expect(gad.score([3, 3, 3, 3, 3, 3, 3]), 21);
    final phq = Screener.depression;
    expect(phq.score(List.filled(9, 0)), 0);
    expect(phq.score(List.filled(9, 3)), 27);
    expect(phq.severity(19), 'Умеренно выраженные симптомы');
    expect(phq.severity(20), 'Выраженные симптомы');
    expect(gad.severity(21), 'Выраженные симптомы');
    expect(Screener.byId('PHQ-8')!.maxScore, 24);
    for (final scale in [gad, phq]) {
      expect(scale.severity(4), 'Минимальные симптомы');
      expect(scale.severity(5), 'Лёгкие симптомы');
      expect(scale.severity(9), 'Лёгкие симптомы');
      expect(scale.severity(10), 'Умеренные симптомы');
      expect(scale.severity(14), 'Умеренные симптомы');
      expect(scale.severity(15), isNot('Умеренные симптомы'));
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
      await openQuestionnaires(tester);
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
      await tapHomeTab(tester, 'Дневник');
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
    'В конце каталога видна ссылка на помощь, короткие шкалы скрыты',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await startApp(tester, MemoryDraftStore());
      await openQuestionnaires(tester);
      for (final label in [
        'PHQ-9 · 9 вопросов',
        'GAD-7 · 7 вопросов',
        'WHO-5 · 5 вопросов',
        'RSES · 10 вопросов',
      ]) {
        final card = find.text(label);
        await tester.scrollUntilVisible(card, 150);
        expect(card, findsOneWidget);
        expect(find.text('PHQ-2 · 2 вопроса'), findsNothing);
        expect(find.text('GAD-2 · 2 вопроса'), findsNothing);
        expect(find.text('PHQ-8 · 8 вопросов'), findsNothing);
      }

      const support = 'Если помощь нужна сейчас';
      await tester.scrollUntilVisible(find.text(support), 150);
      await tester.pumpAndSettle();
      expect(find.text(support).hitTestable(), findsOneWidget);
      await tapLabel(tester, support);
      expect(find.text('Нужна помощь'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PHQ-9 использует девятый ответ для помощи и сохраняет только итог',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final store = MemoryDraftStore();
      await store.write(
        Draft.start(
          'Депрессивные симптомы',
          activityId: 'PHQ-8',
        ).withAnswer('score', '24').complete(),
      );

      const supportPrompt = 'как можно скорее обсудите их со специалистом';
      final scale = Screener.depression;
      for (final endorsedItem in [0, 8]) {
        await startApp(tester, store);
        await openQuestionnaires(tester);
        await tapLabel(tester, scale.title);
        for (var index = 0; index < scale.questions.length; index++) {
          await tapLabel(
            tester,
            index == endorsedItem ? 'Несколько дней' : 'Ни разу',
          );
          await tapLabel(tester, 'Далее');
        }

        final needsSupport = endorsedItem == 8;
        final prompt = find.textContaining(supportPrompt);
        expect(prompt, needsSupport ? findsOneWidget : findsNothing);
        if (needsSupport) {
          await tapLabel(tester, 'Если помощь нужна сейчас');
          expect(find.text('Нужна помощь'), findsOneWidget);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await tapLabel(tester, 'Очень трудно');
        }

        await tapLabel(tester, 'Узнать результат');
        expect(prompt, needsSupport ? findsOneWidget : findsNothing);
        final score = find.text('1 из 27 баллов');
        await tester.scrollUntilVisible(score, 150);
        await tester.pumpAndSettle();
        expect(score, findsOneWidget);
        expect(find.text('Минимальные симптомы'), findsOneWidget);
        expect(find.textContaining('24/27'), findsNothing);
        expect(
          find.text('Трудности в повседневной жизни · очень трудно'),
          needsSupport ? findsOneWidget : findsNothing,
        );
        await tapLabel(tester, 'Сохранить балл на устройстве');
        final entry = (await store.list()).first;
        expect(entry.activityId, 'PHQ-9');
        expect(entry.answers, {'situation': scale.title, 'score': '1'});
      }

      await startApp(tester, store);
      await tapHomeTab(tester, 'Дневник');
      await tapLabel(tester, HomeCopy.entries);
      final saved = find.textContaining('PHQ-9 · 1/27');
      expect(
        (await store.list()).where(
          (entry) =>
              entry.activityId == scale.id && entry.answer('score') == '1',
        ),
        hasLength(2),
      );
      await tester.tap(saved.hitTestable().first);
      await tester.pumpAndSettle();
      expect(find.text('1 из 27 баллов'), findsOneWidget);
      expect(find.textContaining(supportPrompt), findsNothing);
      expect(
        find.textContaining('Трудности в повседневной жизни'),
        findsNothing,
      );
      await tapLabel(tester, 'Если помощь нужна сейчас');
      expect(find.text('Нужна помощь'), findsOneWidget);
    },
  );

  testWidgets(
    'Сбой и повтор сохранения балла, чтение из истории после перезапуска',
    (tester) async {
      final store = MemoryDraftStore();
      await startApp(tester, store);
      await openQuestionnaires(tester);
      final scale = Screener.generalizedAnxiety;
      await tapLabel(tester, scale.title);
      for (var index = 0; index < scale.questions.length; index++) {
        await tapLabel(tester, index == 0 ? 'Несколько дней' : 'Ни разу');
        await tapLabel(
          tester,
          index == scale.questions.length - 1 ? 'Узнать результат' : 'Далее',
        );
      }
      const save = 'Сохранить балл на устройстве';
      final failedWrite = store.nextWrite = Completer<void>();
      await tapLabel(tester, save);
      failedWrite.completeError(StateError('disk'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Не удалось сохранить балл'), findsOneWidget);
      await tapLabel(tester, save);
      final record = (await store.list()).single;
      expect(record.answers, {'situation': scale.title, 'score': '1'});
      final restored = Draft.fromJson(record.toJson());
      expect(restored.activityId, 'GAD-7');
      await startApp(tester, store);
      await tapHomeTab(tester, 'Дневник');
      await tapLabel(tester, HomeCopy.entries);
      await tapLabel(tester, scale.title);
      expect(find.text('1 из 21 баллов'), findsOneWidget);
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
      await tapHomeTab(tester, 'Дневник');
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

      final previous = (await store.list()).single;
      await tapLabel(tester, 'Изменить запись');
      await tapLabel(tester, 'Далее');
      const updatedNote = 'После завтрака послушаю две песни.';
      await tester.enterText(find.byType(EditableText), updatedNote);
      await tester.pumpAndSettle();
      await tapLabel(tester, HomeCopy.entries);
      final updated = (await store.list()).single;
      expect(updated.id, previous.id);
      expect(updated.completed, isTrue);
      expect(updated.answer(practice.steps[1].key), updatedNote);
      expect(find.text(practice.title), findsOneWidget);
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
        sample('PHQ-8', 24, 4),
      ]) {
        await store.write(entry);
      }
      await startApp(tester, store);
      await tapHomeTab(tester, 'Дневник');
      await tapLabel(tester, HomeCopy.entries);
      await tapLabel(tester, 'PHQ-2 · 2');
      expect(find.text('4 из 6 баллов'), findsOneWidget);
      expect(find.textContaining('2/6'), findsOneWidget);
      expect(find.textContaining('5/6'), findsNothing);
      expect(find.textContaining('6/6'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapLabel(tester, 'PHQ-8 · 4');
      expect(find.text('24 из 24 баллов'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapLabel(tester, 'GAD-2 · 1');
      expect(find.text('5 из 6 баллов'), findsOneWidget);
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
      await openQuestionnaires(tester);
      final scale = Screener.generalizedAnxiety;
      await tapLabel(tester, scale.title);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      for (var index = 0; index < scale.questions.length; index++) {
        await tapLabel(tester, 'Почти каждый день');
        await tapLabel(
          tester,
          index == scale.questions.length - 1 ? 'Узнать результат' : 'Далее',
        );
      }
      expect(find.text('21 из 21 баллов'), findsOneWidget);
      await tapLabel(tester, 'Посмотреть подходящие практики');
      expect(find.text(Concern.worry.label), findsOneWidget);
      handle.dispose();
      expect(tester.takeException(), isNull);
    },
  );
}
