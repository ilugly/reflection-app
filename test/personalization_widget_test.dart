import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reflection_app/copy.dart';
import 'package:reflection_app/home_preferences.dart';
import 'package:reflection_app/focus_poster.dart';
import 'package:reflection_app/focus_scenario_pages.dart';
import 'package:reflection_app/main.dart';
import 'package:reflection_app/onboarding_page.dart';
import 'package:reflection_app/point_field.dart';
import 'package:reflection_app/today_page.dart';
import 'package:reflection_app/tool_catalog.dart';

import 'fake_journal_channel.dart';
import 'memory_draft_store.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Онбординг сохраняет первый шаг, настройки меняют его', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    fakeDailyJournals();
    FakeJournalChannel('preferences');
    final store = MemoryDraftStore();

    Future<void> launch() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
      await tester.pumpAndSettle();
    }

    Future<void> choose(String label) => tapVisible(tester, find.text(label));

    await launch();
    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(PointFieldArt), findsOneWidget);
    await choose('Подобрать первый шаг');
    await choose('Мысли не дают покоя');
    expect(find.byType(FocusArtwork), findsNWidgets(3));
    await choose('Всё время думаю, что может пойти не так');
    expect(find.text('Как тревога возвращается?'), findsOneWidget);
    await choose('Уже проверил, но хочется проверить ещё раз');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Как тревога возвращается?'), findsOneWidget);
    await choose('Уже проверил, но хочется проверить ещё раз');
    expect(find.text('Оставить один вопрос открытым'), findsOneWidget);
    await choose('Перейти на главную');

    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.byType(PointFieldArt), findsOneWidget);
    expect(find.text('Оставить один вопрос открытым'), findsOneWidget);
    expect(find.text('Добавить действие заботы'), findsOneWidget);
    expect(find.text(HomeCopy.write), findsOneWidget);

    await launch();
    expect(find.text('Оставить один вопрос открытым'), findsOneWidget);
    await choose('Оставить один вопрос открытым');
    expect(find.byType(FocusScenarioPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tapVisible(tester, find.byTooltip('Настройки'));
    await choose('Выбрать фокус');
    await choose('Изменились настроение или силы');
    await choose('Мне почти ничего не хочется');
    await choose('Хочу сделать хоть что-то небольшое');
    final newTitle = find.descendant(
      of: find.byType(OnboardingPage),
      matching: find.text('Начать с пяти минут'),
    );
    expect(newTitle, findsOneWidget);
    await choose('Сохранить рекомендацию');
    expect(find.byType(OnboardingPage), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Начать с пяти минут'), findsOneWidget);
    expect(find.text('Оставить один вопрос открытым'), findsNothing);
    await tapVisible(tester, find.byTooltip('Настройки'));
    await choose('Выбрать фокус');
    await choose('Убрать рекомендацию');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TodayRecommendation), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Пропуск онбординга можно повторить после ошибки записи', (
    tester,
  ) async {
    fakeDailyJournals();
    final channel = FakeJournalChannel('preferences')..failBeforeWrite = true;
    final store = MemoryDraftStore();

    Future<void> launch() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(FieldApp(name: 'Поле зрения', store: store));
      await tester.pumpAndSettle();
    }

    await launch();
    await tapVisible(tester, find.text('Пропустить'));
    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(
      find.text('Не удалось сохранить выбор. Попробуйте ещё раз.'),
      findsOneWidget,
    );
    channel.failBeforeWrite = false;
    await tapVisible(tester, find.text('Пропустить'));
    expect(find.text('Отметить состояние'), findsOneWidget);
    expect(
      (await const HomePreferencesStore().read()).onboardingCompleted,
      isTrue,
    );
    await launch();
    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.byType(TodayRecommendation), findsNothing);
  });

  testWidgets('При ошибке чтения главная и повторное чтение доступны', (
    tester,
  ) async {
    final channel = FakeJournalChannel('preferences')..failRead = true;
    await tester.pumpWidget(
      FieldApp(name: 'Поле зрения', store: MemoryDraftStore()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.text('Отметить состояние'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Настройки'));
    channel.failRead = false;
    await tapVisible(tester, find.text('Не удалось прочитать настройки'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Настройки'));
    expect(find.text('Не удалось прочитать настройки'), findsNothing);
    await tapVisible(tester, find.text('Выбрать фокус'));
    expect(find.byType(OnboardingPage), findsOneWidget);
  });

  testWidgets('Поиск и избранное открывают существующую практику', (
    tester,
  ) async {
    final store = MemoryDraftStore();
    final favorites = <String>{};
    await tester.pumpWidget(
      MaterialApp(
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
      ),
    );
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
