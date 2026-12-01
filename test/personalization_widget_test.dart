import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/home_preferences.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/tool_catalog.dart';

import 'fake_journal_channel.dart';
import 'home_navigation_finders.dart';
import 'memory_draft_store.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Персонализация меняет главную, но не удаляет инструменты', (tester) async {
    fakeDailyJournals();
    FakeJournalChannel('preferences');
    final store = MemoryDraftStore();

    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Настроить под себя'));
    await tapVisible(tester, find.widgetWithText(CheckboxListTile, 'Личный дневник'));
    await tapVisible(tester, find.text('Подобрать блоки по интересам'));
    await tapVisible(tester, find.text('Сохранить настройки'));

    expect(find.text('Добавить действие заботы'), findsNothing);
    expect(find.text(HomeCopy.write), findsOneWidget);
    expect(find.text('Настроить под себя'), findsNothing);

    final saved = await const HomePreferencesStore().read();
    expect(saved.configured, isTrue);
    expect(saved.interests, {HomeInterest.journaling});

    await tapHomeTab(tester, 'Дневник');
    await tapVisible(tester, find.text('Забота о себе'));
    expect(find.text('Добавить действие заботы'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();
    expect(find.text('Добавить действие заботы'), findsNothing);
    expect(find.text(HomeCopy.write), findsOneWidget);
  });

  testWidgets('Пропуск знакомства сохраняется после перезапуска', (tester) async {
    fakeDailyJournals();
    FakeJournalChannel('preferences');
    final store = MemoryDraftStore();
    await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Не сейчас'));
    expect(find.text('Настроить под себя'), findsNothing);
    expect(find.text('Отметить состояние'), findsOneWidget);
    expect((await const HomePreferencesStore().read()).configured, isTrue);
  });

  testWidgets('Поиск и избранное открывают существующую практику', (tester) async {
    final store = MemoryDraftStore();
    final favorites = <String>{};
    await tester.pumpWidget(MaterialApp(
      home: ToolCatalogPage(
        tools: catalogTools(store, (_, _) {}),
        favorites: favorites,
        onFavorite: (id, enabled) async {
          if (enabled) {
            favorites.add(id);
          } else {
            favorites.remove(id);
          }
        },
      ),
    ));
    await tester.pumpAndSettle();
    final search = find.byType(TextField);
    final practice = find.widgetWithText(ListTile, 'Вернуть одно занятие');
    await tester.enterText(search, 'Вернуть одно занятие');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(practice, findsOneWidget);
    await tapVisible(tester, find.byTooltip('В избранное'));
    expect(favorites, {'practice:activation'});
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Избранное'));
    expect(find.byType(ListTile), findsOneWidget);
    await tapVisible(tester, practice);
    expect(find.text('Начать практику'), findsOneWidget);
  });
}
