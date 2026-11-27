import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/main.dart';

import 'memory_draft_store.dart';

void main() {
  testWidgets('Главный экран и редактор дают действиям доступные подписи', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      FieldApp(name: 'Поле зрения', store: MemoryDraftStore()),
    );
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    await tester.tap(find.text('Моё'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(HomeCopy.write));
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });

  testWidgets('Длинный текст не закрывает действия над клавиатурой', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final store = MemoryDraftStore();
    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Моё'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(HomeCopy.write));
    await tester.pumpAndSettle();
    await tester.tap(find.text(HomeCopy.write));
    await tester.pumpAndSettle();

    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    final phrase = List.filled(8, 'Предложил идею для встречи.').join(' ');
    await tester.enterText(find.byType(EditableText), phrase);
    await tester.pumpAndSettle();

    final finish = find.text(EditorCopy.done);
    await tester.scrollUntilVisible(
      finish,
      160,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(finish);
    await tester.pumpAndSettle();
    expect(finish.hitTestable(), findsOneWidget);
    expect(store.persisted?.situation, phrase);
    expect(tester.takeException(), isNull);
  });
}
