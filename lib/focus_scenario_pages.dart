import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'conversation_review.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'editor.dart';
import 'focus_scenarios.dart';
import 'help_layout.dart';
import 'practices.dart';
import 'theme.dart';

typedef OpenActivityPlan = void Function(BuildContext context, String activity);

class FocusScenarioPage extends StatefulWidget {
  const FocusScenarioPage({
    super.key,
    required this.store,
    required this.id,
    this.entry,
    this.openActivityPlan,
    this.startWithResult = false,
    this.rehearsalType,
  });

  final DraftStore store;
  final ScenarioId id;
  final Draft? entry;
  final OpenActivityPlan? openActivityPlan;
  final bool startWithResult;
  final String? rehearsalType;

  @override
  State<FocusScenarioPage> createState() => _FocusScenarioPageState();
}

enum _Phase { exercise, saved, result }

class _FocusScenarioPageState extends State<FocusScenarioPage> {
  late final _scenario = focusScenarios[widget.id]!;
  late final _fields = [
    for (final stage in _scenario.stages) ...stage.fields,
    ...?_scenario.followUp?.fields,
  ];
  late final _answers = {
    'type': ?widget.rehearsalType,
    ...?widget.entry?.answers,
  };
  late Draft? _entry = widget.entry;
  late _Phase _phase = widget.entry == null
      ? _Phase.exercise
      : widget.startWithResult && _scenario.followUp != null
      ? _Phase.result
      : _Phase.saved;
  Draft? _newEntry;
  int _index = 0;
  bool _saving = false;
  bool _failed = false;
  bool _confirming = false;

  String _answer(String key) => _answers[key]?.trim() ?? '';

  bool _visible(ScenarioField field) =>
      field.about == null || _answer(field.about!).isNotEmpty;

  bool get _changed => _fields.any(
    (field) =>
        _answer(field.key) !=
            (_entry?.answer(field.key) ??
                (field.key == 'type' ? widget.rehearsalType : null) ??
                '') &&
        _visible(field),
  );

  void _edit(String key, String answer) {
    setState(() {
      _answers[key] = answer;
      _failed = false;
    });
  }

  void _move(int index) {
    FocusScope.of(context).unfocus();
    setState(() => _index = index);
  }

  void _setPhase(_Phase phase) {
    FocusScope.of(context).unfocus();
    setState(() {
      _phase = phase;
      _failed = false;
    });
  }

  Future<void> _save() async {
    if (_saving || !_changed) return;
    FocusScope.of(context).unfocus();
    var updated =
        _entry ??
        (_newEntry ??= Draft.start(
          _scenario.title,
          activityId: widget.id.activityId,
        ));
    for (final field in _fields) {
      final value = _visible(field) ? _answer(field.key) : '';
      if (value != updated.answer(field.key)) {
        updated = updated.withAnswer(field.key, value);
      }
    }
    updated = updated.complete();
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.store.write(updated);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _entry = updated;
      _phase = _Phase.saved;
      _saving = false;
    });
  }

  Future<void> _back() async {
    if (_saving || _confirming) return;
    if (_phase == _Phase.exercise && _index > 0) {
      _move(_index - 1);
      return;
    }
    if (_changed) {
      _confirming = true;
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Выйти без сохранения?'),
          content: const Text('Введённые на этот раз ответы не сохранятся.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Остаться'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Выйти'),
            ),
          ],
        ),
      );
      _confirming = false;
      if (!mounted || leave != true) return;
    }
    if (_phase == _Phase.result && !widget.startWithResult) {
      setState(
        () => _answers
          ..clear()
          ..addAll(_entry!.answers),
      );
      _setPhase(_Phase.saved);
    } else {
      Navigator.pop(context);
    }
  }

  String? _display(String key) {
    final field = _fields.firstWhere((field) => field.key == key);
    final value = _answer(key);
    return value.isEmpty || !_visible(field) ? null : field.display(value);
  }

  void _openCollection() => openHelpPage(
    context,
    _ScenarioCollection(
      store: widget.store,
      id: widget.id,
      openActivityPlan: widget.openActivityPlan,
    ),
  );

  Widget _collectionLink() => HelpLink(
    widget.id == ScenarioId.activity ? 'Мои наблюдения' : 'Мои примеры',
    widget.id == ScenarioId.activity
        ? 'Сравнить занятия и выбрать одно для личного плана'
        : 'Перечитать записи и выбрать пример, о котором хочется помнить',
    _openCollection,
    showDivider: false,
  );

  Widget _conversationLink() => HelpLink(
    'Записать ожидание и итог',
    'К записи можно вернуться после разговора',
    () => openHelpPage(context, ConversationReview(store: widget.store)),
  );

  List<Widget> _extraGuidance() {
    if (widget.id == ScenarioId.contact && _index == 1) {
      final example = contactExamples[_answer('need')];
      return [
        _ScenarioNote(
          text: example ?? 'Можно попросить о коротком звонке, предложить прогулку или вернуться в знакомую группу.',
        ),
      ];
    }
    if (widget.id == ScenarioId.rehearsal && _index == 1) {
      return [
        _ScenarioNote(
          text: _answer('type') == 'request'
              ? 'Собеседник отвечает: «Сейчас никак. Это правда нужно сегодня?»'
              : 'Собеседник отвечает: «А если всего на полчаса?»',
        ),
      ];
    }
    return [];
  }

  String? _hint(ScenarioField field) => switch ((widget.id, field.key)) {
    (ScenarioId.rehearsal, 'first_line') when _answer('type') == 'request' =>
      'Можно сегодня выделить пять минут, чтобы сверить сроки?',
    (ScenarioId.rehearsal, 'reply') when _answer('type') == 'request' =>
      'Да, мне нужно уточнить срок. Во сколько тебе будет удобно?',
    (ScenarioId.contact, 'step') => switch (_answer('need')) {
      'together' => 'Предложу прогуляться после работы.',
      'around' => 'Зайду на встречу знакомой группы.',
      _ => field.hint,
    },
    _ => field.hint,
  };

  Widget _editor(ScenarioField field) {
    final about = field.about;
    if (field.options.isNotEmpty) {
      return Column(
        key: ValueKey(field.key),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FieldLabel(field.question),
          RadioGroup<String>(
            groupValue: _answer(field.key),
            onChanged: (value) => _edit(field.key, value ?? ''),
            child: Column(
              children: [
                for (final option in field.options.entries)
                  RadioListTile<String>(
                    value: option.key,
                    toggleable: true,
                    enabled: !_saving,
                    contentPadding: EdgeInsets.zero,
                    title: Text(option.value),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    final label = about == null ? field.question : _answer(about);
    return Column(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: _FieldLabel(label)),
        Semantics(
          label: label,
          child: TextFormField(
            key: ValueKey(field.key),
            initialValue: _answers[field.key],
            readOnly: _saving,
            onChanged: (value) => _edit(field.key, value),
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            enableIMEPersonalizedLearning: false,
            autocorrect: false,
            decoration: InputDecoration(
              hintText: _hint(field),
              hintMaxLines: 3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _form(ScenarioStage stage) {
    final result = _phase == _Phase.result;
    final last = _index == _scenario.stages.length - 1;
    final material = [
      for (final key in stage.recall)
        if (_display(key) case final value?)
          (_fields.firstWhere((field) => field.key == key).question, value),
    ];
    return HelpPage(
      title: 'Практика',
      pageKey: ValueKey((_phase, _index)),
      footer: FilledButton(
        onPressed: _saving
            ? null
            : result
            ? (_changed ? _save : null)
            : !last
            ? () => _move(_index + 1)
            : _changed
            ? _save
            : () => Navigator.pop(context),
        child: Text(
          _saving
              ? 'Сохраняем…'
              : _failed
              ? 'Повторить сохранение'
              : result
              ? 'Сохранить итог'
              : !last
              ? 'Дальше'
              : !_changed
              ? 'Завершить'
              : _scenario.followUp != null
              ? 'Сохранить шаг'
              : 'Сохранить',
          textAlign: TextAlign.center,
        ),
      ),
      children: [
        if (!result && _index == 0) ...[
          Semantics(
            header: true,
            child: Text(
              _scenario.title,
              style: FieldType.heading.copyWith(fontSize: 28),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (!result && _scenario.stages.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Шаг ${_index + 1} из ${_scenario.stages.length}',
              style: const TextStyle(color: FieldColors.accent),
            ),
          ),
        _FieldLabel(stage.title, heading: true),
        if (stage.guidance case final guidance?) ...[
          const SizedBox(height: 8),
          _MutedText(guidance),
        ],
        if (material.isNotEmpty) ...[
          const SizedBox(height: 12),
          _ScenarioNote(
            label: result ? 'Перед попыткой' : 'Из предыдущих ответов',
            details: material,
          ),
        ],
        if (!result)
          for (final note in _extraGuidance()) ...[
            const SizedBox(height: 12),
            note,
          ],
        if (stage.example case final example?) ...[
          const SizedBox(height: 12),
          _ScenarioNote(label: 'Например', text: example),
        ],
        for (final field in stage.fields.where(_visible)) ...[
          const SizedBox(height: 16),
          _editor(field),
        ],
        if (_failed) ...[const SizedBox(height: 12), const _SaveError()],
        if (!result && _index == 0) ...[
          const SizedBox(height: 12),
          const _MutedText('Ответы по желанию. Можно пройти шаги мысленно.'),
          if (widget.id == ScenarioId.activity ||
              widget.id == ScenarioId.strengths)
            _collectionLink(),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: const Text('Об этой технике'),
            children: [
              Text(_scenario.source),
              const SizedBox(height: 4),
              SelectableText(_scenario.sourceUrl),
              if (_scenario.relatedSource case final source?) ...[
                const SizedBox(height: 12),
                Text(source.$1),
                const SizedBox(height: 4),
                SelectableText(source.$2),
              ],
            ],
          ),
        ],
        if (!result &&
            last &&
            widget.id == ScenarioId.procrastination &&
            _answer('point') == 'task')
          HelpLink(
            'Начать с пяти минут',
            'Попробовать меньшую версию задачи',
            () => openHelpPage(
              context,
              ThoughtEditor(
                store: widget.store,
                draft: null,
                practice: practiceById('five_minutes'),
                exitLabel: 'Закрыть практику',
              ),
            ),
          ),
        if (!result && last && widget.id == ScenarioId.rehearsal)
          _conversationLink(),
      ],
    );
  }

  Widget _saved() {
    final entry = _entry!;
    final result = _scenario.followUp;
    final prepare = _scenario.stages.expand((stage) => stage.fields);
    final reply = _answer('reply').isEmpty
        ? _answer('first_line')
        : _answer('reply');
    return HelpPage(
      title: 'Мои записи',
      pageKey: const ValueKey(_Phase.saved),
      footer: result == null
          ? null
          : FilledButton(
              onPressed: () => _setPhase(_Phase.result),
              child: Text(
                awaitsScenarioResult(entry) ? 'Добавить итог' : 'Изменить итог',
              ),
            ),
      children: [
        HelpHeading(_scenario.title),
        if (result != null)
          _MutedText(
            awaitsScenarioResult(entry)
                ? 'Первый шаг сохранён. После попытки сюда можно вернуться из «Моих записей».'
                : 'Первый шаг и итог сохранены.',
          ),
        if (widget.id == ScenarioId.rehearsal && reply.isNotEmpty) ...[
          const SizedBox(height: 12),
          _ScenarioNote(
            label: 'Фраза, которую можно взять с собой',
            text: reply,
          ),
        ],
        if (widget.id == ScenarioId.pause) ...[
          const SizedBox(height: 12),
          _PauseCue(cue: _cue(entry), phrase: _phrase(entry)),
        ],
        const SizedBox(height: 12),
        _ScenarioNote(
          details: _recordDetails(entry, prepare),
          label: result == null ? 'Ваши ответы' : 'Первый шаг',
        ),
        if (result != null && !awaitsScenarioResult(entry)) ...[
          const SizedBox(height: 12),
          _ScenarioNote(
            label: 'Итог',
            details: _recordDetails(entry, result.fields),
          ),
        ],
        const SizedBox(height: 12),
        if (widget.id == ScenarioId.activity ||
            widget.id == ScenarioId.strengths)
          _collectionLink(),
        if (widget.id == ScenarioId.rehearsal) _conversationLink(),
        TextButton(
          onPressed: () => openHelpPage(
            context,
            FocusScenarioPage(
              store: widget.store,
              id: widget.id,
              openActivityPlan: widget.openActivityPlan,
            ),
          ),
          child: const Text('Попробовать ещё раз'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            result != null && awaitsScenarioResult(entry)
                ? 'Вернусь позже'
                : 'Закрыть',
          ),
        ),
        HelpLink('Изменить запись', null, () {
          _move(0);
          _setPhase(_Phase.exercise);
        }, showDivider: false),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop:
        !_saving &&
        !_changed &&
        (_phase == _Phase.saved ||
            _phase == _Phase.exercise && _index == 0 ||
            _phase == _Phase.result && widget.startWithResult),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: switch (_phase) {
      _Phase.exercise => _form(_scenario.stages[_index]),
      _Phase.result => _form(_scenario.followUp!),
      _Phase.saved => _saved(),
    },
  );
}

List<(String, String)> _recordDetails(
  Draft entry,
  Iterable<ScenarioField> fields,
) => [
  for (final field in fields)
    if (entry.answer(field.key).isNotEmpty)
      (
        field.about == null ? field.question : entry.answer(field.about!),
        field.display(entry.answer(field.key)),
      ),
];

String _cue(Draft entry) {
  final moment = entry.answer('moment');
  return moment.isEmpty ? entry.answer('signal') : moment;
}

String? _phrase(Draft entry) {
  final own = entry.answer('own_phrase');
  return own.isEmpty ? pausePhrases[entry.answer('phrase')] : own;
}

class FocusPausePage extends StatefulWidget {
  const FocusPausePage({super.key, required this.store});

  final DraftStore store;

  @override
  State<FocusPausePage> createState() => _PausePageState();
}

class _PausePageState extends State<FocusPausePage> {
  late Future<List<Draft>> _entries = widget.store.list();

  Future<void> _openAnalysis() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            FocusScenarioPage(store: widget.store, id: ScenarioId.pause),
      ),
    );
    if (mounted) {
      final entries = widget.store.list();
      setState(() {
        _entries = entries;
      });
    }
  }

  @override
  Widget build(BuildContext context) => HelpPage(
    title: 'Пауза перед ответом',
    children: [
      const HelpHeading('Возьмите паузу'),
      FutureBuilder(
        future: _entries,
        builder: (context, snapshot) {
          final entries =
              (snapshot.data ?? const <Draft>[])
                  .where((entry) => scenarioIdOf(entry) == ScenarioId.pause)
                  .toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          final picked = entries
              .where((entry) => _phrase(entry) != null)
              .firstOrNull;
          final cue = entries
              .map(_cue)
              .firstWhere((value) => value.isNotEmpty, orElse: () => '');
          return _PauseCue(
            cue: cue,
            phrase: picked == null ? null : _phrase(picked),
          );
        },
      ),
      const SizedBox(height: 16),
      const _MutedText(
        'Можно сказать это одной фразой и отойти. К разговору можно вернуться, когда будет спокойнее.',
      ),
      const SizedBox(height: 16),
      HelpLink(
        'Хочу разобраться после',
        'Подготовить свою подсказку на следующий раз',
        _openAnalysis,
        showDivider: false,
      ),
    ],
  );
}

class _PauseCue extends StatelessWidget {
  const _PauseCue({required this.cue, this.phrase});

  final String cue;
  final String? phrase;

  @override
  Widget build(BuildContext context) => _ScenarioNote(
    label: 'Фраза для паузы',
    text: phrase ?? pausePhrases.values.first,
    details: [if (cue.isNotEmpty) ('Когда пригодится', cue)],
  );
}

class _ScenarioCollection extends StatefulWidget {
  const _ScenarioCollection({
    required this.store,
    required this.id,
    this.openActivityPlan,
  });

  final DraftStore store;
  final ScenarioId id;
  final OpenActivityPlan? openActivityPlan;

  @override
  State<_ScenarioCollection> createState() => _ScenarioCollectionState();
}

class _ScenarioCollectionState extends State<_ScenarioCollection> {
  late Future<List<Draft>> _entries = widget.store.list();
  bool _saving = false;
  bool _failed = false;
  bool get _activities => widget.id == ScenarioId.activity;

  void _reload() {
    final entries = widget.store.list();
    setState(() {
      _entries = entries;
    });
  }

  Future<void> _remember(Draft entry) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.store.write(
        entry.withAnswer(
          rememberedAtKey,
          DateTime.now().toUtc().toIso8601String(),
        ),
      );
      if (mounted) _reload();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _card(Draft entry, {required bool remembered}) {
    final fields = focusScenarios[widget.id]!.stages.expand(
      (stage) => stage.fields,
    );
    final activity = entry.answer('activity');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ScenarioNote(
          label: DateFormat.yMMMd('ru').format(entry.createdAt.toLocal()),
          details: _recordDetails(entry, fields),
        ),
        if (_activities &&
            activity.isNotEmpty &&
            widget.openActivityPlan != null)
          TextButton(
            onPressed: () => widget.openActivityPlan!(context, activity),
            child: const Text('Перенести в личный план'),
          ),
        if (!_activities && !remembered)
          TextButton(
            onPressed: _saving ? null : () => _remember(entry),
            child: const Text('Выбрать этот пример'),
          ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _entries,
    builder: (context, snapshot) {
      final entries =
          (snapshot.data ?? const <Draft>[])
              .where((entry) => scenarioIdOf(entry) == widget.id)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final picks =
          entries
              .where((entry) => entry.answer(rememberedAtKey).isNotEmpty)
              .toList()
            ..sort(
              (a, b) => b
                  .answer(rememberedAtKey)
                  .compareTo(a.answer(rememberedAtKey)),
            );
      final remembered = picks.firstOrNull;
      return HelpPage(
        title: _activities ? 'Мои наблюдения' : 'Мои примеры',
        children: [
          HelpHeading(_activities ? 'Что дают занятия' : 'Что хочется помнить'),
          _MutedText(
            _activities
                ? 'Посмотрите, что было приятным, что дало ощущение «я справился» и сколько сил на это ушло.'
                : 'Выберите один пример, к которому хочется вернуться в трудный день.',
          ),
          const SizedBox(height: 16),
          if (snapshot.connectionState != ConnectionState.done)
            const Center(child: CircularProgressIndicator())
          else if (snapshot.hasError) ...[
            const Text('Не удалось открыть записи.'),
            TextButton(onPressed: _reload, child: const Text('Повторить')),
          ] else if (entries.isEmpty)
            const Text('Здесь появятся записи после практики.')
          else ...[
            if (_failed) const _SaveError(),
            if (remembered != null) ...[
              const _FieldLabel('Пример на трудный день', heading: true),
              const SizedBox(height: 8),
              _card(remembered, remembered: true),
            ],
            for (final entry in entries.where(
              (entry) => entry.id != remembered?.id,
            ))
              _card(entry, remembered: false),
          ],
        ],
      );
    },
  );
}

class _ScenarioNote extends StatelessWidget {
  const _ScenarioNote({this.label, this.text, this.details = const []});

  final String? label;
  final String? text;
  final List<(String, String)> details;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: FieldColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: FieldColors.accentLine),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label case final label?)
            Text(
              label,
              style: const TextStyle(
                color: FieldColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (text case final text?)
            SelectableText(
              text,
              style: const TextStyle(fontSize: 17, height: 1.4),
            ),
          for (final (label, value) in details)
            Column(
              spacing: 2,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_MutedText(label), SelectableText(value)],
            ),
        ],
      ),
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.heading = false});

  final String text;
  final bool heading;

  @override
  Widget build(BuildContext context) => Semantics(
    header: heading,
    child: Text(
      text,
      style: TextStyle(
        fontSize: heading ? 22 : 17,
        height: 1.24,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _MutedText extends StatelessWidget {
  const _MutedText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(color: FieldColors.muted, height: 1.4));
}

class _SaveError extends StatelessWidget {
  const _SaveError();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: const Text('Не удалось сохранить. Попробуйте ещё раз.'),
  );
}
