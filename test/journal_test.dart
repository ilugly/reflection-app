import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/draft.dart';
import 'package:reflection_app/history_copy.dart';
import 'package:reflection_app/main.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(fakeDailyJournals);

  testWidgets(
    'Добровольные шаги можно пропускать, возвращаться и завершить раньше',
    (tester) async {
      final store = MemoryDraftStore();
      await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        final action = find.text(label);
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pumpAndSettle();
      }

      await tapHomeTab(tester, 'Дневник');
      await tap(HomeCopy.write);
      await tester.enterText(
        find.byType(EditableText),
        'Предложил идею коллегам.',
      );
      await tester.pumpAndSettle();
      await tap(EditorCopy.details);
      await tester.enterText(find.byType(EditableText), 'Беспокойство.');
      await tester.pumpAndSettle();
      await tap(EditorCopy.next);
      await tap(EditorCopy.skip);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        isEmpty,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Беспокойство.',
      );
      await tap(EditorCopy.done);
      final saved = (await store.list()).single;
      expect(saved.completed, isTrue);
      expect(saved.answer('emotion'), 'Беспокойство.');
      expect(saved.answer('first_thought'), isEmpty);
      expect(saved.situation, 'Предложил идею коллегам.');
      expect(find.text(HomeCopy.write), findsOneWidget);
    },
  );

  testWidgets(
    'Отмена удаления сохраняет все ответы, подтверждение переживает перезапуск',
    (tester) async {
      final store = MemoryDraftStore();
      final original = Draft.start('Сегодня предложил идею.')
          .withAnswer('emotion', 'Неуверенность.')
          .complete();
      await store.write(original);
      Future<void> openHistory() async {
        await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
        await tester.pumpAndSettle();
        await tapHomeTab(tester, 'Дневник');
        await tester.tap(find.text(HomeCopy.entries));
        await tester.pumpAndSettle();
      }

      await openHistory();
      expect(find.text(original.situation), findsOneWidget);
      await tester.tap(find.byTooltip(HistoryCopy.delete));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(original.situation),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(HistoryCopy.cancel));
      await tester.pumpAndSettle();
      expect((await store.list()).single.toJson(), original.toJson());
      await tester.tap(find.byTooltip(HistoryCopy.delete));
      await tester.pumpAndSettle();
      await tester.tap(find.text(HistoryCopy.delete));
      await tester.pumpAndSettle();
      expect(find.text(HistoryCopy.empty), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await openHistory();
      expect(find.text(HistoryCopy.empty), findsOneWidget);
    },
  );
  testWidgets('История обновляется после создания и редактирования записи', (
    tester,
  ) async {
    final store = MemoryDraftStore();
    final first = Draft.start('Отправил предложение.').complete();
    await store.write(first);
    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();

    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tapHomeTab(tester, 'Дневник');
    await tap(HomeCopy.entries);
    await tap(HomeCopy.write);
    const second = 'Подготовил тему для встречи.';
    await tester.enterText(find.byType(EditableText), second);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(HomeCopy.entries));
    await tester.pumpAndSettle();
    expect(find.text(first.situation), findsOneWidget);
    expect(find.text(second), findsOneWidget);

    final savedId = (await store.read())?.id;
    await tap(second);
    const updated = 'Предложил тему для встречи.';
    await tester.enterText(find.byType(EditableText), updated);
    await tester.pumpAndSettle();
    await tap(EditorCopy.done);

    final entries = await store.list();
    expect(entries, hasLength(2));
    expect(
      entries.singleWhere((entry) => entry.id == savedId).situation,
      updated,
    );
    expect(find.text(updated), findsOneWidget);
    expect(find.text(second), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
