import 'package:material_ui/material_ui.dart';

import 'draft_store.dart';
import 'focus_topics.dart';
import 'focus_poster.dart';
import 'help_layout.dart';
import 'practice_library.dart';
import 'practices.dart';
import 'theme.dart';

class FocusCatalog extends StatelessWidget {
  const FocusCatalog({super.key, required this.store});
  final DraftStore store;

  @override
  Widget build(BuildContext context) => HelpPage(
    title: 'Выбор темы',
    children: [
      const HelpHeading('Что вас беспокоит?'),
      LayoutBuilder(
        builder: (context, bounds) {
          final columns =
              bounds.maxWidth >= 18 * MediaQuery.textScalerOf(context).scale(17)
              ? 2
              : 1;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final topic in focusTopics)
                SizedBox(
                  width: (bounds.maxWidth - (columns - 1) * 8) / columns,
                  child: FocusPoster(
                    topic.title,
                    topic.illustration,
                    onTap: () => openHelpPage(
                      context,
                      FocusDetail(store: store, topic: topic),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class FocusSurvey extends StatelessWidget {
  const FocusSurvey({super.key, required this.store, this.group});
  final DraftStore store;
  final FocusGroup? group;

  @override
  Widget build(BuildContext context) => HelpPage(
    title: 'Подбор темы · ${group == null ? 1 : 2} из 2',
    children: [
      HelpHeading(
        group == null
            ? 'Что заметнее всего в последние дни?'
            : 'Что из этого вам ближе?',
      ),
      if (group == null) ...[
        const Text(
          'Два вопроса помогут выбрать, с чего начать. Здесь можно опираться на свои ощущения. Для оценки симптомов есть опросники в разделе «Тесты».',
        ),
        for (final option in FocusGroup.values)
          HelpLink(
            option.answer,
            null,
            () =>
                openHelpPage(context, FocusSurvey(store: store, group: option)),
          ),
      ] else
        for (final topic in focusTopics.where((t) => t.group == group))
          HelpLink(
            topic.signal,
            null,
            () =>
                openHelpPage(context, FocusDetail(store: store, topic: topic)),
          ),
      TextButton(
        onPressed: () => openHelpPage(context, FocusCatalog(store: store)),
        child: const Text('Посмотреть все темы'),
      ),
    ],
  );
}

class FocusDetail extends StatelessWidget {
  const FocusDetail({super.key, required this.store, required this.topic});
  final DraftStore store;
  final FocusTopic topic;

  @override
  Widget build(BuildContext context) {
    final practice = practiceById(topic.practiceId)!;
    return HelpPage(
      title: 'Работа с темой',
      children: [
        FocusPoster(topic.title, topic.illustration),
        const SizedBox(height: 16),
        Text(
          topic.description,
          style: const TextStyle(fontSize: 17, height: 1.4),
        ),
        for (final section in [
          ('Что попробовать сейчас', topic.action),
          ('После первого шага', topic.followUp),
        ]) ...[
          const SizedBox(height: 20),
          Text(
            section.$1,
            style: const TextStyle(
              color: FieldColors.accent,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(section.$2, style: const TextStyle(fontSize: 16, height: 1.4)),
        ],
        const SizedBox(height: 20),
        HelpLink(
          practice.title,
          'Пошаговая практика',
          () => openHelpPage(
            context,
            PracticeDetail(store: store, practice: practice),
          ),
        ),
      ],
    );
  }
}
