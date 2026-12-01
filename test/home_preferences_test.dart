import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reflection_app/focus_topics.dart';
import 'package:reflection_app/home_preferences.dart';
import 'package:reflection_app/tool_catalog.dart';

import 'fake_journal_channel.dart';
import 'memory_draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Старые настройки и избранное сохраняются при смене фокуса', () async {
    final legacy = {
      'schemaVersion': 1,
      'configured': true,
      'order': [
        'journal',
        'emotions',
        'care',
        'help',
        'plan',
        'continuation',
        'catalog',
      ],
      'hidden': ['catalog', 'care'],
      'interests': ['journaling'],
      'favorites': ['practice:activation'],
    };
    final channel = FakeJournalChannel('preferences')
      ..bytes = jsonEncode(legacy);
    const store = HomePreferencesStore();
    final initial = await store.read();
    expect(initial.onboardingCompleted, isFalse);
    expect(initial.recommendedToolId, isNull);
    expect(initial.favorites, {'practice:activation'});

    await Future.wait([
      store.completeOnboarding('focus_uncertainty'),
      store.setFavorite('practice:five_minutes', true),
    ]);
    final restored = await store.read();
    expect(restored.onboardingCompleted, isTrue);
    expect(restored.recommendedToolId, 'focus_uncertainty');
    expect(restored.favorites, {
      'practice:activation',
      'practice:five_minutes',
    });
    expect(channel.writes, 2);

    channel.failRead = true;
    await expectLater(store.completeOnboarding(null), throwsA(anything));
    expect(channel.writes, 2);
    channel.failRead = false;
    expect((await store.read()).recommendedToolId, 'focus_uncertainty');
    await store.completeOnboarding(null);
    final cleared = await store.read();
    expect(cleared.onboardingCompleted, isTrue);
    expect(cleared.recommendedToolId, isNull);
    expect(cleared.favorites, restored.favorites);
    final saved = jsonDecode(channel.bytes!) as Map<String, dynamic>;
    for (final entry in legacy.entries.where(
      (entry) => entry.key != 'favorites',
    )) {
      expect(saved[entry.key], entry.value);
    }
  });

  test('У каждой ветки онбординга есть существующий инструмент', () {
    final tools = catalogTools(MemoryDraftStore(), (_, _) {});
    final ids = tools.map((tool) => tool.id).toSet();
    expect(ids.length, tools.length);
    for (final topic in focusTopics) {
      for (final choice in topic.choices) {
        expect(
          ids,
          contains(toolIdForFocusChoice(choice)),
          reason: choice.label,
        );
      }
    }
    final irritation = focusTopics.firstWhere(
      (topic) => topic.illustration == 'irritation',
    );
    expect(irritation.choices.map(toolIdForFocusChoice).toSet(), hasLength(3));
    expect(tools.where((tool) => tool.matches('  беспокойство  ')), isNotEmpty);
    expect(tools.where((tool) => tool.matches('неттакогослова')), isEmpty);
    expect(tools.where((tool) => tool.kind == CatalogKind.cbt).length, 6);
  });
}
