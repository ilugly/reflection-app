import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart'
    show RenderParagraph, RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/focus_poster.dart';
import 'package:reflection_app/focus_scenarios.dart';
import 'package:reflection_app/focus_topics.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/practices.dart';

import 'home_navigation_finders.dart';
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
    final scenarios = <ScenarioId>{};
    for (final topic in focusTopics) {
      expect(topic.choices, hasLength(inInclusiveRange(2, 3)));
      for (final choice in topic.choices) {
        if (choice.scenario case final id?) {
          expect(focusScenarios[id], isNotNull);
          scenarios.add(id);
        } else {
          expect(practiceById(choice.practiceId), isNotNull);
        }
      }
    }
    expect(scenarios, unorderedEquals(ScenarioId.values));
    expect(scenarios, hasLength(13));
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
    final artwork = await _mountArtwork(tester, 'judgement', reduced: true);
    final before = await _frame(tester, artwork);
    await tester.pump(const Duration(milliseconds: 1080));
    final during = await _frame(tester, artwork);
    expect(listEquals(during.bytes, before.bytes), isTrue);
    expect(
      during.redIn(const Rect.fromLTRB(327, 90, 565, 145)),
      greaterThan(100),
    );
  });

  testWidgets('На часах вращаются обе стрелки вокруг неподвижной оси', (
    tester,
  ) async {
    final artwork = await _mountArtwork(tester, 'procrastination');
    final rest = await _frame(tester, artwork);
    await tester.pump(const Duration(seconds: 1));
    final moving = await _frame(tester, artwork);
    const rim = Rect.fromLTRB(495, 84, 548, 255);
    const hub = Rect.fromLTRB(623, 227, 633, 237);
    const minuteHand = Rect.fromLTRB(658, 155, 698, 203);
    const hourHand = Rect.fromLTRB(545, 158, 600, 222);
    expect(moving.redIn(rim), rest.redIn(rim));
    expect(moving.redIn(hub), rest.redIn(hub));
    expect(rest.redIn(minuteHand), greaterThan(100));
    expect(moving.redIn(minuteHand), 0);
    expect(
      rest.redCenterY(hourHand) - moving.redCenterY(hourHand),
      greaterThan(10),
    );
    expect(
      moving.redIn(const Rect.fromLTRB(557, 280, 588, 318)),
      greaterThan(60),
    );
  });

  testWidgets('Волна изгибается после прокрутки к иллюстрации', (tester) async {
    final artwork = await _mountArtwork(tester, 'anxiety', belowFold: true);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position
        .jumpTo(1000);
    await tester.pump();
    await tester.pump();
    final rest = await _frame(tester, artwork);
    await tester.pump(const Duration(milliseconds: 1200));
    final moving = await _frame(tester, artwork);
    const left = Rect.fromLTRB(260, 260, 285, 420);
    const right = Rect.fromLTRB(595, 10, 625, 115);
    final leftShift = moving.redCenterY(left) - rest.redCenterY(left);
    final rightShift = moving.redCenterY(right) - rest.redCenterY(right);
    expect(leftShift, lessThan(-8));
    expect(rightShift, greaterThan(8));
    await tester.pumpAndSettle();
    expect(
      listEquals((await _frame(tester, artwork)).bytes, rest.bytes),
      isTrue,
    );
  });

  testWidgets('Веки закрывают зрачок и снова открывают глаз', (tester) async {
    final artwork = await _mountArtwork(tester, 'judgement');
    final open = await _frame(tester, artwork);
    await tester.pump(const Duration(milliseconds: 1080));
    final closed = await _frame(tester, artwork);
    const irisTop = Rect.fromLTRB(327, 90, 565, 145);
    expect(open.redIn(irisTop), greaterThan(200));
    expect(closed.redIn(irisTop), 0);
    expect(
      closed.redIn(const Rect.fromLTRB(170, 184, 730, 211)),
      greaterThan(200),
    );
    await tester.pump(const Duration(milliseconds: 430));
    expect(
      listEquals((await _frame(tester, artwork)).bytes, open.bytes),
      isTrue,
    );
  });

  testWidgets('В помощи в моменте видны четыре темы и оба действия', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      FieldApp(name: 'Поле зрения', store: MemoryDraftStore()),
    );
    await tester.pumpAndSettle();

    await openMomentHelp(tester);
    expect(find.byType(FocusPoster).hitTestable(), findsNWidgets(4));
    final heading = tester.getRect(find.text(HomeCopy.question));
    final firstCard = tester.getRect(find.byType(FocusPoster).first);
    expect(firstCard.top - heading.bottom, 16);
    expect(find.text('Ещё темы').hitTestable(), findsOneWidget);
    expect(find.text('Пройти опрос').hitTestable(), findsOneWidget);
    final title = focusTopics.first.title;
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.text('Работа с темой'), findsOneWidget);
    expect(find.text(title), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
    testWidgets(
      'Длинные названия тем целиком при ширине $width и масштабе $scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 800);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          FieldApp(name: 'Поле зрения', store: MemoryDraftStore()),
        );
        await tester.pumpAndSettle();
        await openMomentHelp(tester);
        final moreTopics = find.text('Ещё темы');
        await tester.scrollUntilVisible(moreTopics, 120);
        await tester.ensureVisible(moreTopics);
        await tester.pumpAndSettle();
        await tester.tap(moreTopics);
        await tester.pumpAndSettle();

        for (final title in ['Прокрастинация', 'Нерешительность']) {
          final label = find.text(title);
          final card = find.ancestor(
            of: label,
            matching: find.byType(FocusPoster),
          );
          final paragraph = tester.renderObject<RenderParagraph>(label);
          final lines = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: title.length),
          );
          expect(lines, hasLength(1), reason: title);
          final labelRect = tester.getRect(label);
          final cardRect = tester.getRect(card);
          expect(labelRect.left, greaterThan(cardRect.left), reason: title);
          expect(labelRect.right, lessThan(cardRect.right), reason: title);
        }
      },
    );
  }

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
        await openMomentHelp(tester);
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
        expect(find.byType(FocusArtwork), findsOneWidget);
        expect(await store.list(), isEmpty);
        final choice = topic.choices.firstWhere(
          (choice) => choice.scenario != null && !choice.immediate,
        );
        await choose(choice.label);
        final scenario = focusScenarios[choice.scenario]!;
        expect(find.text('Практика'), findsOneWidget);
        expect(find.text(scenario.title), findsOneWidget);
        final heading = find.text(scenario.stages.first.title);
        await tester.scrollUntilVisible(
          heading,
          140,
          scrollable: find.byType(Scrollable).first,
        );
        expect(heading, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

Future<GlobalKey> _mountArtwork(
  WidgetTester tester,
  String name, {
  bool reduced = false,
  bool belowFold = false,
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  await tester.runAsync(() async {
    final context = tester.element(find.byType(SizedBox).first);
    for (final suffix in ['', '_red']) {
      await precacheImage(
        AssetImage('assets/focus/$name$suffix.webp'),
        context,
      );
    }
  });
  final poster = SizedBox(
    width: 450,
    child: RepaintBoundary(key: key, child: FocusArtwork(name)),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Center(
          child: belowFold
              ? SingleChildScrollView(
                  child: Column(
                    children: [const SizedBox(height: 1000), poster],
                  ),
                )
              : poster,
        ),
      ),
    ),
  );
  await tester.pump();
  return key;
}

Future<_Frame> _frame(WidgetTester tester, GlobalKey key) async =>
    (await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      try {
        final data = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        return _Frame(data.buffer.asUint8List(), image.width);
      } finally {
        image.dispose();
      }
    }))!;

class _Frame {
  const _Frame(this.bytes, this.width);

  final Uint8List bytes;
  final int width;

  Iterable<int> _redRows(Rect rect) sync* {
    for (var y = rect.top.toInt(); y < rect.bottom; y++) {
      for (var x = rect.left.toInt(); x < rect.right; x++) {
        final i = (y * width + x) * 4;
        if (bytes[i] > 100 && bytes[i] > bytes[i + 1] + 50) yield y;
      }
    }
  }

  int redIn(Rect rect) => _redRows(rect).length;

  double redCenterY(Rect rect) {
    final rows = _redRows(rect).toList();
    return rows.reduce((a, b) => a + b) / rows.length;
  }
}
