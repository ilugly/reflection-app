import 'package:material_ui/material_ui.dart';

import 'draft_store.dart';
import 'focus_poster.dart';
import 'focus_scenario_pages.dart';
import 'focus_scenarios.dart';
import 'focus_topics.dart';
import 'help_layout.dart';
import 'practice_library.dart';
import 'practices.dart';
import 'theme.dart';

class FocusCatalog extends StatelessWidget {
  const FocusCatalog({super.key, required this.store, this.openActivityPlan});
  final DraftStore store;
  final OpenActivityPlan? openActivityPlan;

  @override
  Widget build(BuildContext context) => HelpPage(
    title: 'Выбор темы',
    children: [
      const HelpHeading('Что вас беспокоит?'),
      FocusTopicGrid(
        topics: focusTopics,
        onSelect: (topic) => openHelpPage(
          context,
          FocusDetail(
            store: store,
            topic: topic,
            openActivityPlan: openActivityPlan,
          ),
        ),
      ),
    ],
  );
}

class FocusTopicGrid extends StatelessWidget {
  const FocusTopicGrid({
    super.key,
    required this.topics,
    required this.onSelect,
    this.maxArtHeight = double.infinity,
  });

  final Iterable<FocusTopic> topics;
  final ValueChanged<FocusTopic> onSelect;
  final double maxArtHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      const gap = 8.0;
      final twoColumns =
          bounds.maxWidth >= 18 * MediaQuery.textScalerOf(context).scale(16);
      final width = twoColumns ? (bounds.maxWidth - gap) / 2 : bounds.maxWidth;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final topic in topics)
            SizedBox(
              width: width,
              child: FocusPoster(
                topic.title,
                topic.illustration,
                onTap: () => onSelect(topic),
                maxArtHeight: maxArtHeight,
              ),
            ),
        ],
      );
    },
  );
}

class FocusSurvey extends StatelessWidget {
  const FocusSurvey({
    super.key,
    required this.store,
    this.group,
    this.openActivityPlan,
  });
  final DraftStore store;
  final FocusGroup? group;
  final OpenActivityPlan? openActivityPlan;

  static const _groupIcons = {
    FocusGroup.thoughts: Icons.psychology_outlined,
    FocusGroup.energy: Icons.bolt_rounded,
    FocusGroup.tasks: Icons.checklist_rounded,
    FocusGroup.people: Icons.forum_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final first = group == null;
    return HelpPage(
      title: 'Подбор темы',
      children: [
        Text(
          first ? 'Вопрос 1 из 2' : 'Вопрос 2 из 2',
          style: const TextStyle(
            fontSize: 14,
            color: FieldColors.accent,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: first ? .5 : 1,
            minHeight: 3,
            color: FieldColors.accent,
            backgroundColor: FieldColors.accentLine,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(height: 20),
        HelpHeading(
          first
              ? 'Что заметнее всего в последние дни?'
              : 'Что из этого вам ближе?',
        ),
        if (first) ...[
          const Text(
            'Ориентируйтесь на свои ощущения. Для оценки симптомов есть опросники в разделе «Тесты».',
            style: TextStyle(color: FieldColors.muted),
          ),
          const SizedBox(height: 16),
        ],
        Column(
          spacing: 8,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (first)
              for (final option in FocusGroup.values)
                _SurveyChoice(
                  option.answer,
                  leading: Icon(_groupIcons[option], color: FieldColors.accent),
                  onTap: () => openHelpPage(
                    context,
                    FocusSurvey(
                      store: store,
                      group: option,
                      openActivityPlan: openActivityPlan,
                    ),
                  ),
                )
            else
              for (final topic in focusTopics.where((t) => t.group == group))
                _SurveyChoice(
                  topic.signal,
                  leading: FocusArtwork(topic.illustration),
                  onTap: () => openHelpPage(
                    context,
                    FocusDetail(
                      store: store,
                      topic: topic,
                      openActivityPlan: openActivityPlan,
                    ),
                  ),
                ),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => openHelpPage(
              context,
              FocusCatalog(store: store, openActivityPlan: openActivityPlan),
            ),
            child: const Text('Посмотреть все темы'),
          ),
        ),
      ],
    );
  }
}

class _SurveyChoice extends StatelessWidget {
  const _SurveyChoice(this.label, {required this.leading, required this.onTap});

  final String label;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: FieldColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        side: BorderSide(color: FieldColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            spacing: 12,
            children: [
              Container(
                width: 54,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(7),
                ),
                clipBehavior: Clip.antiAlias,
                child: leading,
              ),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.25,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: FieldColors.accent,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class FocusDetail extends StatelessWidget {
  const FocusDetail({
    super.key,
    required this.store,
    required this.topic,
    this.openActivityPlan,
  });

  final DraftStore store;
  final FocusTopic topic;
  final OpenActivityPlan? openActivityPlan;

  Widget _choice(BuildContext context, FocusChoice choice) {
    final scenario = choice.scenario;
    if (scenario == null) {
      final practice = practiceById(choice.practiceId)!;
      return HelpLink(
        choice.label,
        practice.title,
        () => openHelpPage(
          context,
          PracticeDetail(store: store, practice: practice),
        ),
      );
    }
    return HelpLink(
      choice.label,
      choice.immediate
          ? 'Открыть фразу для паузы'
          : focusScenarios[scenario]!.title,
      () => openHelpPage(
        context,
        choice.immediate
            ? FocusPausePage(store: store)
            : FocusScenarioPage(
                store: store,
                id: scenario,
                openActivityPlan: openActivityPlan,
              ),
      ),
      accented: true,
    );
  }

  @override
  Widget build(BuildContext context) => HelpPage(
    title: 'Работа с темой',
    children: [
      FocusPoster(topic.title, topic.illustration, maxArtHeight: 128),
      const SizedBox(height: 12),
      Text(
        topic.description,
        style: const TextStyle(fontSize: 16, height: 1.4),
      ),
      const SizedBox(height: 20),
      Semantics(
        header: true,
        child: Text(
          topic.question,
          style: const TextStyle(
            fontSize: 21,
            height: 1.25,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(height: 4),
      for (final choice in topic.choices) _choice(context, choice),
    ],
  );
}
