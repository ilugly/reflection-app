import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder findHomeTab(String label) => find.byWidgetPredicate(
  (widget) => widget is NavigationDestination && widget.label == label,
  description: 'вкладка «$label»',
);

Future<void> tapHomeTab(WidgetTester tester, String label) async {
  await tester.tap(findHomeTab(label));
  await tester.pumpAndSettle();
}

Future<void> openQuestionnaires(WidgetTester tester) async {
  await tapHomeTab(tester, 'Прогресс');
  final link = find.text('Опросники');
  if (link.evaluate().isEmpty) await tester.scrollUntilVisible(link, 120);
  await tester.ensureVisible(link);
  await tester.pumpAndSettle();
  await tester.tap(link);
  await tester.pumpAndSettle();
}

Future<void> openMomentHelp(WidgetTester tester) async {
  final link = find.text('Помощь в моменте');
  await tester.ensureVisible(link);
  await tester.pumpAndSettle();
  await tester.tap(link);
  await tester.pumpAndSettle();
}
