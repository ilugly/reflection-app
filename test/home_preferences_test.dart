import 'package:flutter_test/flutter_test.dart';
import 'package:reflection_app/home_preferences.dart';
import 'package:reflection_app/tool_catalog.dart';

import 'fake_journal_channel.dart';
import 'memory_draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Настройки по умолчанию не навязывают выбор интересов', () {
    final value = HomePreferences();
    expect(value.configured, isFalse);
    expect(value.interests, isEmpty);
    expect(value.visible, contains(HomeModule.emotions));
  });

  test('Интересы предлагают разные наборы, ручной порядок сохраняется', () {
    final initial = HomePreferences();
    final journal = initial.suggest([HomeInterest.journaling]);
    final stress = initial.suggest([HomeInterest.stress]);
    expect(journal.visible, contains(HomeModule.journal));
    expect(journal.visible, isNot(contains(HomeModule.plan)));
    expect(stress.visible, contains(HomeModule.plan));
    final custom = journal.copyWith(order: [HomeModule.emotions, ...journal.order]);
    final restored = HomePreferences.fromJson(custom.toJson());
    expect(restored.order.first, HomeModule.emotions);
    expect(restored.visible, custom.visible);
    expect(restored.interests, custom.interests);
    expect(restored.order.length, HomeModule.values.length);
  });

  test('Настройки и избранное восстанавливаются независимо', () async {
    final channel = FakeJournalChannel('preferences');
    const store = HomePreferencesStore();
    final initial = await store.read();
    expect(initial.configured, isFalse);
    await store.setFavorite('practice:activation', true);
    await store.saveLayout(initial.suggest([HomeInterest.goals]));
    final restored = await store.read();
    expect(restored.configured, isTrue);
    expect(restored.favorites, {'practice:activation'});
    expect(restored.interests, {HomeInterest.goals});
    expect(channel.writes, 2);
    channel.failRead = true;
    await expectLater(store.saveLayout(initial), throwsA(anything));
    expect(channel.writes, 2);
    channel.failRead = false;
    expect((await store.read()).favorites, restored.favorites);
    await store.setFavorite('practice:activation', false);
    expect((await store.read()).favorites, isEmpty);
  });

  test('Каталог использует существующие практики и стабильные идентификаторы', () {
    final tools = catalogTools(MemoryDraftStore(), (_, _) {});
    expect(tools.map((tool) => tool.id).toSet().length, tools.length);
    expect(tools.where((tool) => tool.matches('  беспокойство  ')), isNotEmpty);
    expect(tools.where((tool) => tool.matches('неттакогослова')), isEmpty);
    expect(tools.where((tool) => tool.kind == CatalogKind.cbt).length, 6);
  });
}
