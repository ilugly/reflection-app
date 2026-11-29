import 'package:material_ui/material_ui.dart';

import 'draft_store.dart';
import 'help_layout.dart';
import 'practice_library.dart';
import 'practices.dart';
import 'support.dart';
import 'theme.dart';

typedef _Step = ({String choice, String action, String example});

enum Situation {
  decision(
    'Откладываю решение',
    'Решение',
    'Какой конкретный факт изменил бы выбор?',
    'Подумайте об одном бытовом решении с небольшими последствиями.',
    'problem_solving',
    [
      (
        choice: 'Нужно уточнить',
        action: 'Задайте один конкретный вопрос',
        example: 'Перед обедом уточните у организатора, во сколько начнётся встреча.',
      ),
      (
        choice: 'Информации уже хватает',
        action: 'Выберите вариант, который легко изменить',
        example: 'Если главное — успеть пообедать, предложите встретиться в 15:00. Если время не подойдёт, его можно поменять.',
      ),
      (
        choice: 'Пока неясно',
        action: 'Выберите время, когда вернётесь к решению',
        example: 'После обеда выделите пять минут и проверьте, нужен ли ещё какой-то факт для выбора.',
      ),
      (
        choice: 'Свой вариант',
        action: 'Назовите одно действие и удобный момент',
        example: 'После обеда сверю два времени встречи по календарю и предложу то, которое мне подходит.',
      ),
    ],
  ),
  conversation(
    'Откладываю разговор',
    'Разговор',
    'Чего хочется от разговора?',
    'Выберите обычную ситуацию, в которой вам безопасно говорить и можно остановиться.',
    'graded_steps',
    [
      (
        choice: 'Уточнить',
        action: 'Задайте один короткий вопрос',
        example: '«Подскажи, срок до четверга включительно?»',
      ),
      (
        choice: 'Попросить',
        action: 'Начните с небольшой просьбы',
        example: '«Можно сегодня на пять минут сверить сроки?»',
      ),
      (
        choice: 'Обозначить границу',
        action: 'Скажите, что вам сейчас подходит',
        example: '«Сегодня я не успею это обсудить. Могу завтра после обеда».',
      ),
      (
        choice: 'Свой вариант',
        action: 'Подберите одну начальную фразу',
        example: '«У тебя будет пять минут сегодня?» Можно пока просто договориться о времени.',
      ),
    ],
  );

  const Situation(
    this.title,
    this.pageTitle,
    this.question,
    this.guidance,
    this.practiceId,
    this._steps,
  );

  final String title;
  final String pageTitle;
  final String question;
  final String guidance;
  final String practiceId;
  final List<_Step> _steps;
}

class SituationPage extends StatelessWidget {
  const SituationPage({
    super.key,
    required this.store,
    required this.situation,
  });

  final DraftStore store;
  final Situation situation;

  Future<void> _openStep(BuildContext context, _Step step) async {
    final finished = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            _SituationStepPage(store: store, situation: situation, step: step),
      ),
    );
    if (finished == true &&
        context.mounted &&
        ModalRoute.of(context)!.isCurrent) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => HelpPage(
    title: situation.pageTitle,
    children: [
      HelpHeading(situation.question),
      Text(
        situation.guidance,
        style: const TextStyle(
          color: FieldColors.muted,
          fontSize: 16,
          height: 1.45,
        ),
      ),
      const SizedBox(height: 24),
      for (final step in situation._steps)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
            onPressed: () => _openStep(context, step),
            child: Text(step.choice),
          ),
        ),
      TextButton(
        onPressed: () => Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute(builder: (_) => const SupportPage()),
        ),
        child: const Text('Ситуация небезопасна'),
      ),
    ],
  );
}

class _SituationStepPage extends StatefulWidget {
  const _SituationStepPage({
    required this.store,
    required this.situation,
    required this.step,
  });

  final DraftStore store;
  final Situation situation;
  final _Step step;

  @override
  State<_SituationStepPage> createState() => _SituationStepPageState();
}

class _SituationStepPageState extends State<_SituationStepPage> {
  bool _showNote = false;

  @override
  Widget build(BuildContext context) {
    final practice = practiceById(widget.situation.practiceId)!;
    return HelpPage(
      title: 'Первый шаг',
      footer: FilledButton(
        onPressed: () => Navigator.of(context).pop(true),
        child: const Text('Завершить'),
      ),
      children: [
        HelpHeading(widget.step.action),
        DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: FieldColors.accent)),
          ),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, top: 4, bottom: 4),
            child: Text(
              widget.step.example,
              style: const TextStyle(fontSize: 18, height: 1.45),
            ),
          ),
        ),
        if (widget.situation == Situation.conversation) ...[
          const SizedBox(height: 12),
          const Text(
            'Можно ограничиться одной фразой или договориться о времени.',
          ),
        ],
        const SizedBox(height: 16),
        if (_showNote)
          const TextField(
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            enableIMEPersonalizedLearning: false,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: 'Ваш шаг',
              helperText: 'Текст исчезнет при выходе.',
              helperMaxLines: 2,
            ),
          )
        else
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _showNote = true),
              child: const Text('Добавить заметку'),
            ),
          ),
        const SizedBox(height: 8),
        HelpLink(
          practice.title,
          'Полная практика КПТ',
          () => openHelpPage(
            context,
            PracticeDetail(store: widget.store, practice: practice),
          ),
        ),
      ],
    );
  }
}
