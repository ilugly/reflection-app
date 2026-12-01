import 'package:material_ui/material_ui.dart';

import 'help_layout.dart';
import 'practice_plan.dart';
import 'practices.dart';

typedef _Goal = ({String title, String step, String shortStep});

const _goals = <PlanTopic, List<_Goal>>{
  PlanTopic.worry: [
    (
      title: 'Принять отложенное решение',
      step: 'Записать один факт, который помог бы выбрать, и решить, где его узнать.',
      shortStep: 'Назвать один недостающий факт.',
    ),
    (
      title: 'Вернуться к разговору',
      step: 'Выбрать один вопрос и договориться об удобном времени для разговора.',
      shortStep: 'Сформулировать первый вопрос для себя.',
    ),
  ],
  PlanTopic.mood: [
    (
      title: 'Чаще выходить на воздух',
      step: 'Выйти из дома на две минуты.',
      shortStep: 'Провести минуту у открытого окна.',
    ),
    (
      title: 'Вернуться к любимому занятию',
      step: 'Уделить две минуты занятию, по которому скучаете.',
      shortStep: 'Подготовить то, что понадобится для занятия.',
    ),
    (
      title: 'Связаться с другом',
      step: 'Написать короткое приветствие человеку, с которым хочется связаться.',
      shortStep: 'Выбрать, кому хочется написать.',
    ),
  ],
};

typedef SavePracticePlan = Future<void> Function(
  PlanTopic topic,
  String goal,
  String step,
  String shortStep,
  PracticeSchedule schedule,
  bool tried,
);

class PracticePlanSetup extends StatefulWidget {
  const PracticePlanSetup({super.key, required this.onSave, this.onSkip});

  final SavePracticePlan onSave;
  final Future<void> Function()? onSkip;

  @override
  State<PracticePlanSetup> createState() => _PracticePlanSetupState();
}

enum _SetupPage { topic, examples, goal, customGoal, preview, schedule }

class _PracticePlanSetupState extends State<PracticePlanSetup> {
  final _goalText = TextEditingController();
  final _stepText = TextEditingController();
  _SetupPage _page = _SetupPage.topic;
  PlanTopic? _topic;
  _Goal? _goal;
  bool _custom = false;
  bool _tried = false;
  bool _skipping = false;
  bool _skipFailed = false;

  @override
  void dispose() {
    _goalText.dispose();
    _stepText.dispose();
    super.dispose();
  }

  void _show(_SetupPage page) {
    if (!_skipping) setState(() => _page = page);
  }

  void _selectTopic(PlanTopic topic) {
    _topic = topic;
    _show(_SetupPage.goal);
  }

  void _selectGoal(_Goal goal, {bool custom = false}) {
    _goal = goal;
    _custom = custom;
    _tried = false;
    _show(_SetupPage.preview);
  }

  void _back() => _show(switch (_page) {
    _SetupPage.topic ||
    _SetupPage.examples ||
    _SetupPage.goal => _SetupPage.topic,
    _SetupPage.customGoal => _SetupPage.goal,
    _SetupPage.preview => _custom ? _SetupPage.customGoal : _SetupPage.goal,
    _SetupPage.schedule => _SetupPage.preview,
  });

  Future<void> _skip() async {
    if (_skipping) return;
    final skip = widget.onSkip;
    if (skip == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _skipping = true;
      _skipFailed = false;
    });
    try {
      await skip();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _skipping = false;
          _skipFailed = true;
        });
      }
    }
  }

  Future<void> _tryNow() async {
    if (_skipping) return;
    final tried = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            PracticePlanAttempt(step: _goal!.step, shortStep: _goal!.shortStep),
      ),
    );
    if (mounted && tried == true) {
      _tried = true;
      _show(_SetupPage.schedule);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_page == _SetupPage.schedule) {
      return PracticeSchedulePage(
        key: const ValueKey(_SetupPage.schedule),
        onBack: _back,
        onSkip: _skip,
        skipLabel: widget.onSkip == null ? 'Закрыть' : 'Пропустить',
        skipFailed: _skipFailed,
        skipping: _skipping,
        onSave: (schedule) => widget.onSave(
          _topic!,
          _goal!.title,
          _goal!.step,
          _goal!.shortStep,
          schedule,
          _tried,
        ),
      );
    }
    return PopScope<void>(
      canPop: _page == _SetupPage.topic && !_skipping,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_skipping) _back();
      },
      child: HelpPage(
        title: 'Личный план',
        pageKey: ValueKey(_page),
        children: [
          ...switch (_page) {
            _SetupPage.topic => [
              const HelpHeading('Что сейчас больше мешает?'),
              for (final topic in PlanTopic.values)
                HelpLink(topic.label, null, () => _selectTopic(topic)),
              HelpLink('Пока не знаю', null, () => _show(_SetupPage.examples)),
            ],
            _SetupPage.examples => [
              const HelpHeading('Какая ситуация вам знакома?'),
              HelpLink(
                'Откладываю решение или разговор',
                null,
                () => _selectTopic(PlanTopic.worry),
              ),
              HelpLink(
                'На привычные занятия стало меньше сил',
                null,
                () => _selectTopic(PlanTopic.mood),
              ),
            ],
            _SetupPage.goal => [
              const HelpHeading('Что хотелось бы снова делать?'),
              for (final goal in _goals[_topic]!)
                HelpLink(goal.title, null, () => _selectGoal(goal)),
              HelpLink(
                'Свой вариант',
                null,
                () => _show(_SetupPage.customGoal),
              ),
            ],
            _SetupPage.customGoal => [
              const HelpHeading('Что хотелось бы снова делать?'),
              TextField(
                controller: _goalText,
                decoration: const InputDecoration(labelText: 'Моя цель'),
                maxLength: 120,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _stepText,
                decoration: const InputDecoration(
                  labelText: 'Первый небольшой шаг',
                ),
                maxLength: 160,
                maxLines: 2,
                onChanged: (_) => setState(() {}),
              ),
              FilledButton(
                onPressed:
                    _goalText.text.trim().isEmpty ||
                        _stepText.text.trim().isEmpty
                    ? null
                    : () {
                        FocusScope.of(context).unfocus();
                        _selectGoal((
                          title: _goalText.text.trim(),
                          step: _stepText.text.trim(),
                          shortStep: 'Подготовьте всё для начала или уделите этому шагу одну минуту.',
                        ), custom: true);
                      },
                child: const Text('Дальше'),
              ),
            ],
            _SetupPage.preview => [
              HelpHeading(
                practices.firstWhere((p) => p.id == _topic!.practiceId).title,
              ),
              Text(
                _topic == PlanTopic.mood
                    ? 'Короткая версия занятия поможет попробовать вернуться к тому, что вам важно.'
                    : 'Один конкретный шаг поможет вернуться к тому, что вы откладываете.',
              ),
              const SizedBox(height: 16),
              Text(_goal!.step),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _tryNow,
                child: const Text('Попробовать'),
              ),
              TextButton(
                onPressed: () => _show(_SetupPage.schedule),
                child: const Text('Выбрать расписание'),
              ),
            ],
            _SetupPage.schedule => const <Widget>[],
          },
          if (_page != _SetupPage.topic)
            TextButton(
              onPressed: _skipping ? null : _back,
              child: const Text('Назад'),
            ),
          if (_skipFailed)
            const _PlanError('Не удалось сохранить выбор. Попробуйте ещё раз.'),
          TextButton(
            onPressed: _skipping ? null : _skip,
            child: Text(widget.onSkip == null ? 'Закрыть' : 'Пропустить'),
          ),
        ],
      ),
    );
  }
}

class PracticeSchedulePage extends StatefulWidget {
  const PracticeSchedulePage({
    super.key,
    required this.onSave,
    this.initial,
    this.planStep,
    this.onBack,
    this.onSkip,
    this.skipLabel = 'Пропустить',
    this.skipping = false,
    this.skipFailed = false,
  });

  final PracticeSchedule? initial;
  final String? planStep;
  final Future<void> Function(PracticeSchedule) onSave;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;
  final String skipLabel;
  final bool skipping;
  final bool skipFailed;

  @override
  State<PracticeSchedulePage> createState() => _PracticeSchedulePageState();
}

class _PracticeSchedulePageState extends State<PracticeSchedulePage> {
  static const _days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
  static const _dayLabels = [
    'Понедельник',
    'Вторник',
    'Среда',
    'Четверг',
    'Пятница',
    'Суббота',
    'Воскресенье',
  ];

  late final _moment = TextEditingController(text: widget.initial?.moment);
  late PlanRhythm _rhythm = widget.initial?.rhythm ?? PlanRhythm.asNeeded;
  late final _weekdays = {...?widget.initial?.weekdays};
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _moment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || widget.skipping) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onSave(
        PracticeSchedule(
          _rhythm,
          _rhythm.usesWeekdays ? _weekdays : const [],
          _moment.text.trim(),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _saving || widget.skipping;
    return PopScope<void>(
      canPop: widget.onBack == null && !busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) widget.onBack?.call();
      },
      child: HelpPage(
        title: 'Личный план',
        children: [
          const HelpHeading('Когда повторять шаг?'),
          if (widget.planStep case final step?) ...[
            Text(step, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
          ],
          if (widget.initial != null)
            const Text('Новое расписание начнёт действовать завтра.'),
          RadioGroup<PlanRhythm>(
            groupValue: _rhythm,
            onChanged: (value) {
              if (!busy && value != null) setState(() => _rhythm = value);
            },
            child: Column(
              children: [
                for (final rhythm in PlanRhythm.values)
                  RadioListTile(
                    contentPadding: EdgeInsets.zero,
                    enabled: !busy,
                    value: rhythm,
                    title: Text(rhythm.label),
                  ),
              ],
            ),
          ),
          if (_rhythm.usesWeekdays) ...[
            const SizedBox(height: 8),
            const Text('Выберите дни недели'),
            Wrap(
              spacing: 8,
              children: [
                for (var index = 0; index < _days.length; index++)
                  Semantics(
                    label: _dayLabels[index],
                    child: FilterChip(
                      label: Text(_days[index]),
                      selected: _weekdays.contains(index + 1),
                      onSelected: busy
                          ? null
                          : (selected) => setState(() {
                              if (selected) {
                                _weekdays.add(index + 1);
                              } else {
                                _weekdays.remove(index + 1);
                              }
                            }),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _moment,
            enabled: !busy,
            maxLength: 60,
            decoration: const InputDecoration(
              labelText: 'Момент дня по желанию',
              hintText: 'Например, после обеда',
            ),
          ),
          if (_failed || widget.skipFailed)
            const _PlanError('Не удалось сохранить выбор. Попробуйте ещё раз.'),
          FilledButton(
            onPressed: busy || (_rhythm.usesWeekdays && _weekdays.isEmpty)
                ? null
                : _save,
            child: Text(_saving ? 'Сохраняем…' : 'Сохранить план'),
          ),
          if (widget.onBack != null)
            TextButton(
              onPressed: busy ? null : widget.onBack,
              child: const Text('Назад'),
            ),
          if (widget.onSkip != null)
            TextButton(
              onPressed: busy ? null : widget.onSkip,
              child: Text(widget.skipLabel),
            ),
        ],
      ),
    );
  }
}

class PracticePlanAttempt extends StatefulWidget {
  const PracticePlanAttempt({
    super.key,
    required this.step,
    required this.shortStep,
    this.onComplete,
  });

  final String step;
  final String shortStep;
  final Future<void> Function()? onComplete;

  @override
  State<PracticePlanAttempt> createState() => _PracticePlanAttemptState();
}

class _PracticePlanAttemptState extends State<PracticePlanAttempt> {
  bool _saving = false;
  bool _failed = false;

  Future<void> _complete() async {
    if (_saving) return;
    final complete = widget.onComplete;
    if (complete == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await complete();
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<bool>(
    canPop: !_saving,
    child: HelpPage(
      title: 'Личный план',
      children: [
        const HelpHeading('Попробуйте свой шаг'),
        Text(widget.step),
        const SizedBox(height: 16),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Короткий вариант'),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(widget.shortStep),
            ),
            const SizedBox(height: 12),
          ],
        ),
        if (_failed)
          const _PlanError('Не удалось сохранить отметку. Попробуйте ещё раз.'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _saving ? null : _complete,
          child: Text(_saving ? 'Сохраняем…' : 'Уже сделал'),
        ),
      ],
    ),
  );
}

class _PlanError extends StatelessWidget {
  const _PlanError(this.message);
  final String message;

  @override
  Widget build(BuildContext context) =>
      Semantics(liveRegion: true, child: Text(message));
}
