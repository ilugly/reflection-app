import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/draft.dart';
import 'package:reflection_app/home.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/moment_help_page.dart';
import 'package:reflection_app/practice_plan_store.dart';
import 'package:reflection_app/theme.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

void setScreen(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> tap(WidgetTester tester, String label) async {
  final target = find.text(label).hitTestable();
  expect(target, findsOneWidget);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(fakeDailyJournals);

  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    testWidgets('Действия главной $size доступны с черновиком и без него', (
      tester,
    ) async {
      setScreen(tester, size);
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      addTearDown(tester.view.resetPadding);
      final store = MemoryDraftStore();
      for (final hasDraft in [false, true]) {
        if (hasDraft) await store.write(Draft.start('Старый черновик'));
        await tester.pumpWidget(
          FieldApp(key: ValueKey(hasDraft), name: 'Поле зрения', store: store),
        );
        await tester.pumpAndSettle();
        expect(find.text('Поле зрения'), findsNothing);
        expect(
          find.text(DateFormat.MMMMd('ru').format(DateTime.now())),
          findsNothing,
        );
        expect(find.text('Отметить состояние').hitTestable(), findsOneWidget);
        for (final label in [
          hasDraft ? HomeCopy.resume : HomeCopy.write,
          'Помощь в моменте',
          'Настройки',
        ]) {
          final action = label == 'Настройки'
              ? find.byTooltip(label)
              : find.text(label);
          await tester.ensureVisible(action);
          await tester.pumpAndSettle();
          expect(action.hitTestable(), findsOneWidget);
        }
        final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
        expect(bar.height, 52);
        expect(
          bar.labelBehavior,
          NavigationDestinationLabelBehavior.alwaysHide,
        );
        for (final tab in ['Сегодня', 'Практики', 'Дневник', 'Прогресс']) {
          expect(findHomeTab(tab).hitTestable(), findsOneWidget);
        }
      }
    });
  }

  testWidgets('Запись с главной можно продолжить после возврата', (
    tester,
  ) async {
    final store = MemoryDraftStore();
    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();
    await tap(tester, HomeCopy.write);
    await tester.enterText(find.byType(EditableText), 'Мысль по дороге домой');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, HomeCopy.resume);
    expect(find.text('Мысль по дороге домой'), findsOneWidget);
  });

  testWidgets('Выбор ситуации ведёт к действию без записи', (tester) async {
    setScreen(tester, const Size(360, 640));
    final store = MemoryDraftStore();
    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();

    expect(find.text('Откладываю решение'), findsNothing);
    await tap(tester, 'Помощь в моменте');
    await tap(tester, 'Откладываю решение');
    expect(find.text('Чего я жду, чтобы решиться?'), findsOneWidget);
    await tap(tester, 'Нужно уточнить');
    expect(
      find.text('Задайте один конкретный вопрос').hitTestable(),
      findsOneWidget,
    );
    await tap(tester, 'Завершить');
    expect(find.byType(MomentHelpPage), findsOneWidget);

    await tester.ensureVisible(find.text('Откладываю разговор'));
    await tester.pumpAndSettle();
    await tap(tester, 'Откладываю разговор');
    expect(find.text('Чего хочется от разговора?'), findsOneWidget);
    await tap(tester, 'Попросить');
    expect(
      find.text('«Можно сегодня на пять минут сверить сроки?»').hitTestable(),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Чего хочется от разговора?'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MomentHelpPage), findsOneWidget);
    expect(await store.list(), isEmpty);
  });

  testWidgets('Опасная ситуация ведёт к помощи и обратно на главную', (
    tester,
  ) async {
    final store = MemoryDraftStore();
    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();

    await tap(tester, 'Помощь в моменте');
    await tap(tester, 'Откладываю разговор');
    await tap(tester, 'Ситуация небезопасна');
    expect(find.text('Если ситуация небезопасна'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MomentHelpPage), findsOneWidget);
    expect(await store.list(), isEmpty);
  });

  testWidgets('После практики системный возврат сохраняет исходную вкладку', (
    tester,
  ) async {
    final store = MemoryDraftStore();
    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();

    await tapHomeTab(tester, 'Практики');
    await tap(tester, 'Откладываю или избегаю');
    await tap(tester, 'Приблизиться маленьким шагом');
    await tap(tester, 'Начать практику');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Практики КПТ'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Отметить состояние'), findsOneWidget);
  });

  testWidgets('Выделение вкладки перемещается внутри панели на узком экране', (
    tester,
  ) async {
    setScreen(tester, const Size(320, 640));
    tester.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(
      FieldApp(name: 'Поле зрения', store: MemoryDraftStore()),
    );
    await tester.pumpAndSettle();

    final indicator = find.byKey(const ValueKey('home-navigation-indicator'));
    final homeTab = findHomeTab('Сегодня');
    expect(
      Theme.of(tester.element(homeTab)).splashFactory,
      NoSplash.splashFactory,
    );
    final start = tester.getCenter(homeTab);
    final end = tester.getCenter(findHomeTab('Прогресс'));
    expect(
      find.ancestor(
        of: indicator,
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.shape is StadiumBorder,
        ),
      ),
      findsOneWidget,
    );
    final decoration = tester.widget<DecoratedBox>(indicator).decoration;
    expect(
      decoration,
      isA<ShapeDecoration>().having(
        (d) => d.shape,
        'shape',
        isA<StadiumBorder>(),
      ),
    );
    expect(
      tester.getSize(indicator).width,
      greaterThan(tester.getSize(indicator).height),
    );
    expect(
      tester.getRect(indicator).left,
      greaterThan(tester.getRect(homeTab).left),
    );
    expect(tester.getCenter(indicator), start);
    expect(tester.getRect(find.byType(NavigationBar)).bottom, lessThan(616));

    await tester.tap(findHomeTab('Прогресс'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    expect(tester.getCenter(indicator).dx, greaterThan(start.dx));
    expect(tester.getCenter(indicator).dx, lessThan(end.dx));

    await tester.pumpAndSettle();
    expect(tester.getCenter(indicator), end);
    expect(find.text('Опросники'), findsOneWidget);
  });

  testWidgets('На iPhone панель ближе к нижней полосе жестов', (tester) async {
    setScreen(tester, const Size(390, 844));
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.resetPadding);
    final home = QuietFieldHome(
      store: MemoryDraftStore(),
      planStore: const SecurePracticePlanStore(),
    );

    for (final (platform, expectedGap) in [
      (TargetPlatform.android, 38),
      (TargetPlatform.iOS, 28),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: fieldTheme.copyWith(platform: platform),
          home: home,
        ),
      );
      await tester.pumpAndSettle();
      final capsule = find.ancestor(
        of: find.byType(NavigationBar),
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.shape is StadiumBorder,
        ),
      );
      expect(844 - tester.getRect(capsule).bottom, expectedGap);
    }
  });

  testWidgets('На 320 px и 200% действие доступно с открытой клавиатурой', (
    tester,
  ) async {
    setScreen(tester, const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetViewInsets);
    final semantics = tester.ensureSemantics();

    final store = MemoryDraftStore();
    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();
    expect(find.text('Отметить состояние').hitTestable(), findsOneWidget);
    final bar = find.byType(NavigationBar);
    expect(
      tester.widget<NavigationBar>(bar).labelBehavior,
      NavigationDestinationLabelBehavior.alwaysHide,
    );
    for (final tab in ['Сегодня', 'Практики', 'Дневник', 'Прогресс']) {
      final target = findHomeTab(tab).hitTestable();
      expect(target, findsOneWidget);
      expect(tester.getSize(target).shortestSide, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel(RegExp('$tab\n')), findsOneWidget);
    }
    await tester.ensureVisible(find.text('Помощь в моменте'));
    await tester.pumpAndSettle();
    await tap(tester, 'Помощь в моменте');
    final decision = find.text('Откладываю решение');
    await tester.scrollUntilVisible(decision, 120);
    await tester.ensureVisible(decision);
    await tester.pumpAndSettle();
    await tap(tester, 'Откладываю решение');
    final own = find.text('Свой вариант');
    await tester.scrollUntilVisible(own, 150);
    await tester.ensureVisible(own);
    await tester.pumpAndSettle();
    await tap(tester, 'Свой вариант');
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    final note = find.text('Добавить заметку');
    await tester.scrollUntilVisible(note, 140);
    await tester.ensureVisible(note);
    await tester.pumpAndSettle();
    await tap(tester, 'Добавить заметку');
    await tester.enterText(find.byType(EditableText), 'Спрошу после встречи.');
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    final finish = find.text('Завершить').hitTestable();
    expect(tester.getRect(finish).bottom, lessThan(380));
    await tap(tester, 'Завершить');
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.byType(MomentHelpPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    expect(await store.list(), isEmpty);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
