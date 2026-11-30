import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reflection_app/focus_poster.dart';
import 'package:material_ui/material_ui.dart';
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

  testWidgets(
    'Десять иллюстраций доступны локально и учитывают уменьшение движения',
    (tester) async {
      final names = focusTopics
          .map((topic) => topic.illustration)
          .whereType<String>()
          .toSet();
      expect(names, hasLength(10));
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final name in names) {
        expect(manifest.listAssets(), contains('assets/focus/$name.webp'));
        expect(
          manifest.listAssets(),
          contains('assets/focus/${name}_red.webp'),
        );
      }
      for (final reduced in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: const FocusPoster('Тревога', 'anxiety'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final animation = find.descendant(
          of: find.byType(FocusPoster),
          matching: find.byType(TweenAnimationBuilder<double>),
        );
        expect(animation, reduced ? findsNothing : findsOneWidget);
      }
    },
  );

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

        final topic = focusTopics.last;
        await choose(survey ? 'Пройти опрос' : 'Выбрать тему');
        if (survey) {
          await choose(topic.group.answer);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await choose(topic.group.answer);
          await choose(topic.signal);
        } else {
          await choose(topic.title);
        }
        expect(find.text(topic.title), findsOneWidget);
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
