import 'package:material_ui/material_ui.dart';

import 'conversation_review.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'editor.dart';
import 'focus_scenario_pages.dart';
import 'focus_scenarios.dart';
import 'help_layout.dart';
import 'practice_library.dart';
import 'practices.dart';
import 'screeners.dart';
import 'screening_pages.dart';

Widget entryPage(
  DraftStore store,
  Draft? entry,
  String exitLabel, {
  OpenActivityPlan? openActivityPlan,
}) {
  final id = entry?.activityId;
  if (entry == null || id == null) {
    return ThoughtEditor(store: store, draft: entry, exitLabel: exitLabel);
  }
  if (id == ConversationReview.activityId) {
    return ConversationReview(store: store, entry: entry);
  }
  if (scenarioIdOf(entry) case final scenario?) {
    return FocusScenarioPage(
      store: store,
      id: scenario,
      entry: entry,
      openActivityPlan: openActivityPlan,
    );
  }
  final practice = practiceById(id);
  if (practice != null) {
    if (entry.completed) {
      return PracticeDetail(store: store, practice: practice, entry: entry);
    }
    return ThoughtEditor(
      store: store,
      draft: entry,
      practice: practice,
      exitLabel: exitLabel,
    );
  }
  final scale = Screener.byId(id);
  final score = int.tryParse(entry.answer('score'));
  if (scale != null && score != null && scale.acceptsScore(score)) {
    return ScreeningResult(
      store: store,
      scale: scale,
      score: score,
      savedEntry: entry,
    );
  }
  return const HelpPage(
    title: 'Мои записи',
    children: [
      Text('Для просмотра этой записи нужна совместимая версия приложения.'),
    ],
  );
}
