import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/main.dart';

import 'memory_draft_store.dart';

void main() {
  testWidgets('На узком экране с крупным текстом видны вопрос и оба действия', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      FieldApp(name: 'Поле зрения', store: MemoryDraftStore()),
    );
    await tester.pumpAndSettle();
    expect(find.text(HomeCopy.question), findsOneWidget);
    final viewport = tester.getRect(find.byType(CustomScrollView));
    for (final label in [HomeCopy.write, HomeCopy.entries]) {
      final action = find.text(label);
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      final rect = tester.getRect(action);
      expect(rect.top, greaterThanOrEqualTo(viewport.top));
      expect(rect.bottom, lessThanOrEqualTo(viewport.bottom));
    }
    expect(tester.takeException(), isNull);
  });
}
