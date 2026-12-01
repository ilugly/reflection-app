import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/point_field.dart';

void main() {
  testWidgets('Точки плавно движутся только при разрешённой анимации', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.detached,
      ),
    );

    Future<void> render({required bool reduceMotion}) => tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: const Center(child: PointFieldArt(height: 180)),
      ),
    );

    final transform = find.descendant(
      of: find.byType(PointFieldArt),
      matching: find.byType(Transform),
    );
    double y() =>
        tester.widget<Transform>(transform).transform.getTranslation().y;

    await render(reduceMotion: false);
    await tester.pump();
    expect(y(), 0);
    await tester.pump(const Duration(seconds: 3));
    expect(y(), inInclusiveRange(2, 3));
    await tester.pump(const Duration(seconds: 7));
    expect(y(), inInclusiveRange(-3, -2));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    final stopped = y();
    await tester.pump(const Duration(seconds: 3));
    expect(y(), stopped);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await render(reduceMotion: true);
    await tester.pumpAndSettle();
    expect(transform, findsNothing);
    expect(find.byType(CustomPaint), findsOneWidget);
  });
}
