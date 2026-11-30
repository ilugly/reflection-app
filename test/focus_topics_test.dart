import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/focus_poster.dart';
import 'package:reflection_app/focus_topics.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/practices.dart';

import 'memory_draft_store.dart';

void main() {
  test('У каждой темы есть вариант в опросе и доступная практика', () {
    expect(focusTopics.length, inInclusiveRange(10, 15));
    expect(
      focusTopics.map((t) => t.title).toSet(),
      hasLength(focusTopics.length),
    );
    for (final group in FocusGroup.values) {
      final options = focusTopics.where((topic) => topic.group == group);
      expect(options.length, greaterThan(1));
      expect(options.map((t) => t.signal).toSet(), hasLength(options.length));
    }
    for (final topic in focusTopics) {
      expect(practiceById(topic.practiceId), isNotNull);
    }
  });

  testWidgets('У каждой темы есть оба слоя иллюстрации', (tester) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    for (final topic in focusTopics) {
      final name = topic.illustration;
      expect(
        manifest.listAssets(),
        contains('assets/focus/$name.webp'),
        reason: topic.title,
      );
      expect(manifest.listAssets(), contains('assets/focus/${name}_red.webp'));
    }
  });

  testWidgets('Иллюстрация учитывает настройку уменьшения движения', (
    tester,
  ) async {
    for (final reduced in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(reduced),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: const FocusPoster('Тревога', 'anxiety'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 450));
      final motion = find.descendant(
        of: find.byType(FocusPoster),
        matching: find.byType(FractionalTranslation),
      );
      if (reduced) {
        expect(motion, findsNothing);
      } else {
        expect(
          tester.widget<FractionalTranslation>(motion).translation,
          isNot(Offset.zero),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<FractionalTranslation>(motion).translation,
          Offset.zero,
        );
      }
    }
  });

  testWidgets('На главной видны четыре темы и оба действия', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      FieldApp(name: 'Поле зрения', store: MemoryDraftStore()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FocusPoster).hitTestable(), findsNWidgets(4));
    expect(find.text('Ещё темы').hitTestable(), findsOneWidget);
    expect(find.text('Пройти опрос').hitTestable(), findsOneWidget);
    final title = focusTopics.first.title;
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.text('Работа с темой'), findsOneWidget);
    expect(find.text(title), findsOneWidget);
  });

  for (final survey in [true, false]) {
    testWidgets(
      'До практики через ${survey ? "опрос" : "плашку"} на узком экране',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final store = MemoryDraftStore();
        await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
        await tester.pumpAndSettle();
        Future<void> choose(String title) async {
          final target = find.text(title);
          await tester.scrollUntilVisible(
            target,
            180,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        final topic = focusTopics.singleWhere(
          (topic) => topic.title == (survey ? 'Раздражение' : 'Прокрастинация'),
        );
        await choose(survey ? 'Пройти опрос' : 'Ещё темы');
        if (survey) {
          expect(find.text('Вопрос 1 из 2'), findsOneWidget);
          await choose(topic.group.answer);
          expect(find.text('Вопрос 2 из 2'), findsOneWidget);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await choose(topic.group.answer);
          await choose(topic.signal);
        } else {
          await choose(topic.title);
        }
        expect(find.text(topic.title), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(FocusPoster),
            matching: find.byType(Image),
          ),
          findsNWidgets(2),
        );
        expect(await store.list(), isEmpty);
        final practice = practiceById(topic.practiceId)!;
        await choose(practice.title);
        await choose('Начать практику');
        expect(find.text(practice.steps.first.question), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
