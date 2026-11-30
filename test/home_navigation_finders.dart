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
