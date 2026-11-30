import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/draft.dart';
import 'package:reflection_app/history.dart';
import 'package:reflection_app/history_copy.dart';
import 'package:reflection_app/history_error.dart';
import 'package:reflection_app/theme.dart';

import 'memory_draft_store.dart';

class _FailingHistoryStore extends MemoryDraftStore {
  final retry = Completer<List<Draft>>();
  int readAttempts = 0;

  @override
  Future<List<Draft>> list() async {
    if (++readAttempts == 1) throw StateError('Test read failure');
    return retry.future;
  }
}

void main() {
  testWidgets('Ошибка истории анимируется один раз', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: fieldTheme,
        home: EntryHistory(store: _FailingHistoryStore()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(HistoryLoadError), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.text(HistoryCopy.loadError), findsOneWidget);
  });

  testWidgets('Без анимации повтор открывает историю на узком экране', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 360);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = _FailingHistoryStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: fieldTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: EntryHistory(store: store),
      ),
    );
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    final retry = find.text(EditorCopy.retry);
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pump();
    expect(find.byType(HistoryLoadError), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(store.readAttempts, 2);
    store.retry.complete([]);
    await tester.pumpAndSettle();
    expect(find.text(HistoryCopy.empty), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
