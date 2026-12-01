import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/conversation_review.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/draft.dart';
import 'package:reflection_app/draft_store.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/moment_help_page.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      120,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(fakeDailyJournals);

  testWidgets('На узком экране у трёх разборов есть посильный шаг', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = MemoryDraftStore();
    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();
    await _tap(tester, 'Помощь в моменте');

    const paths = [
      (
        'Откладываю решение',
        'Чего я жду, чтобы решиться?',
        'Жду, пока буду увереннее',
        'Выберите вариант, который легко изменить',
      ),
      (
        'Мысли крутятся',
        'Какая мысль возвращается чаще всего?',
        'Могу назвать одну мысль',
        'Сформулируйте её одной фразой',
      ),
      (
        'После всего нет сил',
        'Что сейчас по силам?',
        'Взять паузу',
        'Отложите одно несрочное дело',
      ),
    ];
    for (final (label, question, choice, action) in paths) {
      await _tap(tester, label);
      expect(find.text(question), findsOneWidget);
      await _tap(tester, choice);
      expect(find.text(action), findsOneWidget);
      await _tap(tester, 'Завершить');
    }
    expect(await store.list(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Сравнение переживает сбой, перезапуск и дополнение из истории', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    Future<void> enterField(String label, String value) async {
      final field = find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.label == label,
        ),
        matching: find.byType(TextField),
      );
      if (field.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          field,
          120,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pumpAndSettle();
    }

    const channel = MethodChannel('dev.local.reflection_app/draft');
    final messenger = tester.binding.defaultBinaryMessenger;
    const store = SecureDraftStore();
    final journal = Draft.start('Старый черновик.');
    var stored = jsonEncode(journal.toJson());
    var failAfterWrite = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'read') return stored;
      if (call.method == 'write') {
        stored = call.arguments as String;
        if (failAfterWrite) {
          failAfterWrite = false;
          throw PlatformException(code: 'save-failed');
        }
        return null;
      }
      throw MissingPluginException(call.method);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    Future<void> startApp() async {
      await tester.pumpWidget(
        const FieldApp(name: 'Поле зрения', store: store),
      );
      await tester.pumpAndSettle();
    }

    await startApp();
    await _tap(tester, 'Помощь в моменте');
    await _tap(tester, 'Откладываю разговор');
    await _tap(tester, 'Попросить');
    await _tap(tester, 'Записать ожидание и итог');
    expect(await store.list(), hasLength(1));

    const expectation = 'Думал, что мне сразу откажут.';
    await enterField('О каком разговоре?', 'Разговор о сроках');
    await enterField('Чего я ожидал?', expectation);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Выйти без сохранения?'), findsOneWidget);
    await _tap(tester, 'Остаться');
    await _tap(tester, 'Сохранить в «Моих записях»');
    expect(find.text(expectation, skipOffstage: false), findsOneWidget);
    final firstAttempt = (await store.list()).first;
    expect(firstAttempt.activityId, ConversationReview.activityId);
    await _tap(tester, EditorCopy.retry);
    expect(find.byType(MomentHelpPage), findsOneWidget);
    expect(await store.list(), hasLength(2));

    await tester.pumpWidget(const SizedBox.shrink());
    await startApp();
    expect((await store.read())?.toJson(), journal.toJson());
    await tapHomeTab(tester, 'Дневник');
    await _tap(tester, HomeCopy.entries);
    expect(find.textContaining('Добавить итог разговора'), findsOneWidget);
    await _tap(tester, firstAttempt.situation);
    await tester.scrollUntilVisible(
      find.text(expectation),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(expectation), findsOneWidget);

    const observed = 'Попросили уточнить сроки.';
    await enterField('Что произошло?', observed);
    await tester.pumpAndSettle();
    await _tap(tester, 'Сохранить в «Моих записях»');
    expect(find.textContaining('Итог разговора'), findsOneWidget);
    final saved = (await store.list()).singleWhere(
      (entry) => entry.activityId == ConversationReview.activityId,
    );
    expect(saved.id, firstAttempt.id);
    expect(saved.answer(ConversationReview.expectationKey), expectation);
    expect(saved.answer(ConversationReview.observedKey), observed);
    expect((await store.read())?.toJson(), journal.toJson());
    await _tap(tester, firstAttempt.situation);
    await tester.scrollUntilVisible(
      find.text(observed),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(observed), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
