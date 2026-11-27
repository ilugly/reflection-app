import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/draft_store.dart';
import 'package:reflection_app/main.dart';

import 'memory_draft_store.dart';

const _first = 'Отправил идею в рабочий чат.';
const _updated = 'Отправил идею в рабочий чат. До вечера никто не ответил.';

Future<void> openNewEditor(WidgetTester tester, DraftStore store) async {
  await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Моё'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(HomeCopy.write));
  await tester.pumpAndSettle();
  expect(find.text(EditorCopy.question), findsOneWidget);
}

void main() {
  testWidgets('Пробелы и выход из пустого редактора не создают запись', (
    tester,
  ) async {
    final store = MemoryDraftStore();
    await openNewEditor(tester, store);
    await tester.enterText(find.byType(EditableText), '   ');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(HomeCopy.write), findsOneWidget);
    expect(store.attempts, isEmpty);
    expect(store.persisted, isNull);
  });

  testWidgets(
    'Быстрые правки записываются по порядку, последняя переживает повторный запуск',
    (tester) async {
      final store = MemoryDraftStore();
      await openNewEditor(tester, store);
      final firstWrite = store.nextWrite = Completer<void>();
      await tester.enterText(find.byType(EditableText), _first);
      await tester.pump();
      expect(store.attempts, [_first]);
      expect(find.text(EditorCopy.saved), findsNothing);

      await tester.enterText(find.byType(EditableText), 'Отправил идею.');
      await tester.enterText(find.byType(EditableText), _updated);
      await tester.pump();
      expect(store.attempts, [_first]);
      firstWrite.complete();
      await tester.pumpAndSettle();
      expect(store.persisted?.situation, _updated);
      expect(find.text(EditorCopy.saved), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Моё'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(HomeCopy.resume));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        _updated,
      );
    },
  );

  testWidgets(
    'Ошибка записи сохраняет текст в редакторе и позволяет повторить',
    (tester) async {
      final store = MemoryDraftStore();
      await openNewEditor(tester, store);
      final failedWrite = store.nextWrite = Completer<void>();
      await tester.enterText(find.byType(EditableText), _first);
      await tester.pump();
      failedWrite.completeError(Exception('test write failure'));
      await tester.pumpAndSettle();
      expect(store.persisted, isNull);
      expect(find.text(EditorCopy.saved), findsNothing);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        _first,
      );

      await tester.tap(find.text(EditorCopy.retry));
      await tester.pumpAndSettle();
      expect(store.persisted?.situation, _first);
      expect(find.text(EditorCopy.saved), findsOneWidget);
    },
  );

  testWidgets('Возврат ждёт записи последней фразы', (tester) async {
    final store = MemoryDraftStore();
    await openNewEditor(tester, store);
    final writing = store.nextWrite = Completer<void>();
    await tester.enterText(find.byType(EditableText), _updated);
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text(EditorCopy.question), findsOneWidget);
    expect(store.persisted, isNull);

    writing.complete();
    await tester.pumpAndSettle();
    expect(find.text(HomeCopy.resume), findsOneWidget);
    expect(store.persisted?.situation, _updated);
  });
}
