import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/daily_record.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/self_care_pages.dart';
import 'package:reflection_app/self_care_record.dart';
import 'package:reflection_app/self_care_store.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Повтор после сбоя сохраняет одну категорию, запись и дневной ориентир',
    () async {
      final native = FakeJournalChannel('self_care');
      const store = SecureCareStore();
      final night = DateTime(2026, 12, 1, 23, 59);
      final morning = DateTime(2026, 12, 2);
      final first = CareRecord(
        stamp: DailyStamp.start(night),
        categoryId: CareAction.food.id,
      );
      final custom = CareRecord(
        stamp: DailyStamp.start(morning),
        categoryId: '',
        note: 'Рисовал после работы',
        gratitude: 'Выделил время',
      );
      await Future.wait([store.setDailyGoal(3), store.save(first)]);
      native.failAfterWrite = true;
      await expectLater(
        store.save(custom, newCategory: 'Творчество'),
        throwsA(isA<PlatformException>()),
      );
      native.failAfterWrite = false;
      await store.save(custom, newCategory: 'Творчество');
      final second = CareRecord(
        stamp: DailyStamp.start(morning),
        categoryId: CareAction.rest.id,
      );
      await store.save(second);
      final journal = await SecureCareStore().read();
      expect(journal.entries, hasLength(3));
      expect(journal.customCategories.single.label, 'Творчество');
      expect(
        journal.entries
            .where((entry) => entry.note.isNotEmpty)
            .single
            .gratitude,
        'Выделил время',
      );
      expect(journal.countOn(night), 1);
      expect(journal.countOn(morning), 2);
      expect(journal.dailyGoal, 3);

      await store.setDailyGoal(null);
      await store.remove(second.stamp.id);
      final reopened = await store.read();
      expect(reopened.dailyGoal, isNull);
      expect(reopened.countOn(morning), 1);
    },
  );

  testWidgets('Забота и ориентир работают на 320 px при тексте 200%', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    FakeJournalChannel('self_care');
    const store = SecureCareStore();

    await tester.pumpWidget(
      FieldApp(name: 'Поле зрения', store: MemoryDraftStore()),
    );
    await tester.pumpAndSettle();

    Future<void> tap(String label) async {
      final target = find.text(label);
      if (target.evaluate().isEmpty) {
        await tester.scrollUntilVisible(target, 140);
      }
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap(careAddLabel);
    await tap('Отдых');
    expect(tester.testTextInput.isVisible, isFalse);
    await tap('Сохранить');

    await tapHomeTab(tester, 'Дневник');
    await tap(careHistoryTitle);
    await tap(careAddLabel);
    await tap('Своя категория');
    await tester.enterText(find.byType(TextField), 'Творчество');
    await tap('Сохранить');
    expect(find.text('Творчество'), findsOneWidget);
    expect((await store.read()).entries, hasLength(2));
    await tap('Творчество');
    await tap('Движение');
    await tap('Сохранить');
    expect(find.text('Движение'), findsOneWidget);
    expect(find.text('Творчество'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapHomeTab(tester, 'Сегодня');
    await tester.tap(find.byTooltip('Настройки'));
    await tester.pumpAndSettle();
    await tap(careGoalTitle);
    await tap('Показывать ориентир');
    await tester.enterText(find.byType(TextField), '4');
    await tap('Сохранить');
    expect((await store.read()).dailyGoal, 4);

    await tap(careGoalTitle);
    await tap('Показывать ориентир');
    await tap('Сохранить');
    expect((await store.read()).dailyGoal, isNull);
    expect(tester.takeException(), isNull);
  });
}
