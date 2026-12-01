import 'package:material_ui/material_ui.dart';

import 'conversation_review.dart';
import 'draft_store.dart';
import 'focus_scenario_pages.dart';
import 'focus_scenarios.dart';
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
    'Чего я жду, чтобы решиться?',
    'Подумайте об одном бытовом решении с небольшими последствиями.',
    'problem_solving',
    [
      (
        choice: 'Нужно уточнить',
        action: 'Задайте один конкретный вопрос',
        example: 'Перед обедом уточните у организатора, во сколько начнётся встреча.',
      ),
      (
        choice: 'Жду, пока буду увереннее',
        action: 'Выберите вариант, который легко изменить',
        example: 'Предложите встретиться в 15:00. Если время не подойдёт, его можно поменять.',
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
  ),
  loopingThoughts(
    'Мысли крутятся',
    'Мысли крутятся',
    'Какая мысль возвращается чаще всего?',
    'Можно заметить одну мысль, даже если в голове сейчас многое сразу.',
    'worry_time',
    [
      (
        choice: 'Могу назвать одну мысль',
        action: 'Сформулируйте её одной фразой',
        example: '«Переживаю, что завтра забуду важную деталь». Затем спросите себя, есть ли одно действие, которое поможет вам подготовиться.',
      ),
      (
        choice: 'Пока трудно выделить одну',
        action: 'Вспомните, когда мысли начали крутиться',
        example: 'Вспомните, чем вы занимались в тот момент. Этого достаточно для первого шага.',
      ),
    ],
  ),
  drained(
    'После всего нет сил',
    'После всего нет сил',
    'Что сейчас по силам?',
    'Выберите один маленький шаг на ближайшие минуты.',
    'activation',
    [
      (
        choice: 'Сделать что-то маленькое',
        action: 'Выберите одно короткое дело',
        example:
            'Например, налейте стакан воды. После этого можно остановиться.',
      ),
      (
        choice: 'Взять паузу',
        action: 'Отложите одно несрочное дело',
        example: 'Оставьте несрочный ответ на потом и посидите несколько минут без этой задачи.',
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
      if (situation == Situation.loopingThoughts ||
          situation == Situation.drained) ...[
        _SituationArtwork(tangled: situation == Situation.loopingThoughts),
        const SizedBox(height: 24),
      ],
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

class _SituationArtwork extends StatelessWidget {
  const _SituationArtwork({required this.tangled});

  final bool tangled;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: FieldColors.surface,
        border: Border.all(color: FieldColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: SizedBox(
        height: 96,
        child: CustomPaint(painter: _ThoughtLine(tangled)),
      ),
    ),
  );
}

class _ThoughtLine extends CustomPainter {
  const _ThoughtLine(this.tangled);

  final bool tangled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final stroke = Paint()
      ..color = FieldColors.muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    if (!tangled) {
      canvas.drawLine(const Offset(-15, 0), const Offset(8, 0), stroke);
      canvas.drawCircle(
        const Offset(14, 0),
        1.6,
        Paint()..color = FieldColors.accent,
      );
      return;
    }
    final line = Path()
      ..moveTo(-46, 10)
      ..cubicTo(-27, 21, 43, -30, 30, -32)
      ..cubicTo(3, -43, -47, 22, -5, 27)
      ..cubicTo(40, 35, 40, -26, 8, -24)
      ..cubicTo(-25, -22, -36, 16, -24, 21)
      ..cubicTo(-7, 29, 17, -33, -11, -32)
      ..cubicTo(-47, -29, -13, 27, 12, 14)
      ..cubicTo(28, 7, 27, -5, 46, -3);
    canvas.drawPath(line, stroke);
    canvas.drawCircle(
      const Offset(46, -3),
      1.8,
      Paint()..color = FieldColors.accent,
    );
  }

  @override
  bool shouldRepaint(_ThoughtLine oldDelegate) =>
      oldDelegate.tangled != tangled;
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

  Future<void> _openReview() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ConversationReview(store: widget.store),
      ),
    );
    if (saved == true && mounted) Navigator.of(context).pop(true);
  }

  ScenarioId? get _scenarioForStep => switch (widget.situation) {
    Situation.decision when widget.step == Situation.decision._steps[1] =>
      ScenarioId.decision,
    Situation.conversation
        when widget.step == Situation.conversation._steps[1] ||
            widget.step == Situation.conversation._steps[2] =>
      ScenarioId.rehearsal,
    Situation.loopingThoughts => ScenarioId.rumination,
    Situation.drained => ScenarioId.energy,
    _ => null,
  };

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
        if (_scenarioForStep case final id?)
          HelpLink(
            focusScenarios[id]!.title,
            null,
            () => openHelpPage(
              context,
              FocusScenarioPage(
                store: widget.store,
                id: id,
                rehearsalType: widget.situation == Situation.conversation
                    ? widget.step.choice == 'Попросить'
                          ? 'request'
                          : 'refuse'
                    : null,
              ),
            ),
          ),
        if (widget.situation == Situation.conversation)
          HelpLink(
            'Записать ожидание и итог',
            'К записи можно вернуться после разговора',
            _openReview,
          ),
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
