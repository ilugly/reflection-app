import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'draft.dart';
import 'draft_store.dart';
import 'help_layout.dart';
import 'practice_library.dart';
import 'screeners.dart';
import 'support.dart';
import 'theme.dart';

const _cardShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(20)),
  side: BorderSide(color: FieldColors.line),
);

const _mutedText = TextStyle(color: FieldColors.muted, height: 1.35);

extension on Screener {
  IconData get icon => switch (this) {
    Screener.anxiety || Screener.generalizedAnxiety => Icons.waves_rounded,
    Screener.mood ||
    Screener.depressiveSymptoms ||
    Screener.depression => Icons.cloud_outlined,
    Screener.wellBeing => Icons.wb_sunny_outlined,
    Screener.selfEsteem => Icons.person_outline_rounded,
  };
}

class ScreeningList extends StatelessWidget {
  const ScreeningList({super.key, required this.store, required this.onOpen});
  final DraftStore store;
  final ValueChanged<Widget> onOpen;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
    children: [
      const HelpHeading('Опросники'),
      const Text(
        'Шкалы для взрослых. Результат можно обсудить со специалистом.',
        style: _mutedText,
      ),
      for (final (label, scales) in const [
        (
          'Тревога и настроение',
          [Screener.depression, Screener.generalizedAnxiety],
        ),
        (
          'Самочувствие и самооценка',
          [Screener.wellBeing, Screener.selfEsteem],
        ),
      ]) ...[
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 12),
          child: Semantics(
            header: true,
            child: Text(
              label,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        for (final scale in scales)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _QuestionnaireCard(
              scale: scale,
              onTap: () => onOpen(ScreeningForm(store: store, scale: scale)),
            ),
          ),
      ],
      const SizedBox(height: 12),
      const Text(
        'Ответы исчезают при выходе из опросника. Итоговый балл можно сохранить на устройстве.',
        style: _mutedText,
      ),
      const SupportLink(),
    ],
  );
}

class _QuestionnaireCard extends StatelessWidget {
  const _QuestionnaireCard({required this.scale, required this.onTap});
  final Screener scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: FieldColors.surface,
    shape: _cardShape,
    clipBehavior: Clip.antiAlias,
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: FieldColors.accentSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      scale.icon,
                      size: 20,
                      color: FieldColors.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${scale.id} · ${scale.questionCount}',
                      style: _mutedText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: FieldColors.accent,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                scale.title,
                style: const TextStyle(
                  fontSize: 21,
                  height: 1.15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(scale.description, style: _mutedText),
            ],
          ),
        ),
      ),
    ),
  );
}

class ScreeningForm extends StatefulWidget {
  const ScreeningForm({
    super.key,
    required this.store,
    required this.scale,
    this.replaceEntry,
  });
  final DraftStore store;
  final Screener scale;
  final Draft? replaceEntry;
  @override
  State<ScreeningForm> createState() => _ScreeningFormState();
}

class _ScreeningFormState extends State<ScreeningForm> {
  static const _impactQuestion =
      'Если Вы положительно ответили на какие-нибудь пункты, то оцените, насколько трудно Вам было работать, заниматься домашними делами или общаться с людьми из-за этих проблем?';
  static const _impactOptions = [
    'Совсем не трудно',
    'Немного трудно',
    'Очень трудно',
    'Чрезвычайно трудно',
  ];

  int _step = 0;
  late final _answers = List<int?>.filled(widget.scale.questions.length, null);
  int? _impactAnswer;

  bool get _isImpactStep => _step == _answers.length;
  bool get _asksAboutImpact =>
      widget.scale == Screener.depression &&
      _answers.any((answer) => (answer ?? 0) > 0);
  bool get _needsSupport =>
      widget.scale == Screener.depression && (_answers.last ?? 0) > 0;
  bool get _isLastQuestion => _step == _answers.length - 1;

  Future<void> _next() async {
    if (!_isImpactStep) {
      if (_answers[_step] == null) return;
      if (!_isLastQuestion || _asksAboutImpact) {
        setState(() => _step++);
        return;
      }
    }

    final impact = _impactAnswer;
    final result = ScreeningResult(
      store: widget.store,
      scale: widget.scale,
      score: widget.scale.score(_answers.cast<int>()),
      needsSupport: _needsSupport,
      replaceEntry: widget.replaceEntry,
      impact: _isImpactStep && impact != null ? _impactOptions[impact] : null,
    );
    final navigator = Navigator.of(context);
    if (widget.replaceEntry == null) {
      navigator.pushReplacement<void, void>(
        MaterialPageRoute(builder: (_) => result),
      );
    } else {
      final changed = await navigator.push<bool>(
        MaterialPageRoute(builder: (_) => result),
      );
      if (mounted && changed == true) navigator.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final answer = _isImpactStep ? _impactAnswer : _answers[_step];
    final options = _isImpactStep ? _impactOptions : widget.scale.options;
    final showsResult = _isImpactStep || (_isLastQuestion && !_asksAboutImpact);

    return HelpPage(
      title: widget.scale.id,
      pageKey: ValueKey(_step),
      footer: FilledButton(
        onPressed: _isImpactStep || answer != null ? _next : null,
        child: Text(
          showsResult ? 'Узнать результат' : 'Далее',
          textAlign: TextAlign.center,
        ),
      ),
      children: [
        if (_isImpactStep) ...[
          if (_needsSupport) ...[
            const _PhqSupport(),
            const SizedBox(height: 16),
          ],
          const Text('Дополнительный вопрос · по желанию', style: _mutedText),
        ] else ...[
          Semantics(
            liveRegion: true,
            child: Text(
              'Вопрос ${_step + 1} из ${_answers.length}',
              style: _mutedText,
            ),
          ),
          const SizedBox(height: 10),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: (_step + 1) / _answers.length,
              minHeight: 4,
              borderRadius: BorderRadius.circular(2),
              color: FieldColors.accent,
              backgroundColor: FieldColors.line,
            ),
          ),
        ],
        const SizedBox(height: 16),
        _ScreeningPanel(
          children: [
            if (!_isImpactStep) ...[
              Text(widget.scale.instruction, style: _mutedText),
              const SizedBox(height: 8),
            ],
            Semantics(
              header: true,
              child: Text(
                _isImpactStep ? _impactQuestion : widget.scale.questions[_step],
                style: const TextStyle(
                  fontSize: 21,
                  height: 1.25,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        RadioGroup<int>(
          groupValue: answer,
          onChanged: (value) => setState(() {
            if (_isImpactStep) {
              _impactAnswer = value;
            } else {
              // Any change to the symptoms can change the impact they have.
              if (_answers[_step] != value) _impactAnswer = null;
              _answers[_step] = value;
            }
          }),
          child: Column(
            children: [
              for (final (index, option) in options.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: answer == index
                        ? FieldColors.accentSurface
                        : FieldColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: answer == index
                            ? FieldColors.accent
                            : FieldColors.line,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: RadioListTile<int>(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      activeColor: FieldColors.accent,
                      title: Text(option),
                      value: index,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_step > 0)
          TextButton(
            onPressed: () => setState(() => _step--),
            child: const Text('Предыдущий вопрос', textAlign: TextAlign.center),
          ),
      ],
    );
  }
}

class ScreeningResult extends StatefulWidget {
  const ScreeningResult({
    super.key,
    required this.store,
    required this.scale,
    required this.score,
    this.savedEntry,
    this.replaceEntry,
    this.needsSupport = false,
    this.impact,
  });
  final DraftStore store;
  final Screener scale;
  final int score;
  final Draft? savedEntry;
  final Draft? replaceEntry;
  final bool needsSupport;
  final String? impact;
  @override
  State<ScreeningResult> createState() => _ScreeningResultState();
}

class _ScreeningResultState extends State<ScreeningResult> {
  late bool _saved = widget.savedEntry != null;
  bool _saving = false;
  bool _error = false;
  late final _record =
      widget.savedEntry ??
      (widget.replaceEntry ??
              Draft.start(widget.scale.title, activityId: widget.scale.id))
          .withAnswer('score', widget.score.toString())
          .complete();

  late final _previous = _previousResult();

  Future<Draft?> _previousResult() async {
    final entries = await widget.store.list();
    return entries
        .where(
          (entry) =>
              entry.activityId == widget.scale.id &&
              entry.createdAt.isBefore(_record.createdAt) &&
              entry.id != _record.id &&
              entry.completed &&
              _savedScore(entry) != null,
        )
        .firstOrNull;
  }

  int? _savedScore(Draft entry) {
    final score = int.tryParse(entry.answer('score'));
    return score != null && widget.scale.acceptsScore(score) ? score : null;
  }

  Future<void> _edit() async {
    final navigator = Navigator.of(context);
    final changed = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) => ScreeningForm(
          store: widget.store,
          scale: widget.scale,
          replaceEntry: _record,
        ),
      ),
    );
    if (mounted && changed == true) navigator.pop();
  }

  Future<void> _save() async {
    if (_saving || _saved) return;
    setState(() {
      _saving = true;
      _error = false;
    });
    try {
      await widget.store.write(_record);
      if (!mounted) return;
      if (widget.replaceEntry != null) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _saved = true);
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      PopScope(canPop: !_saving, child: _resultPage(context));

  Widget _resultPage(BuildContext context) => HelpPage(
    title: 'Результат',
    children: [
      if (widget.needsSupport) ...[
        const _PhqSupport(),
        const SizedBox(height: 16),
      ],
      _ScreeningPanel(
        children: [
          Text('${widget.scale.id} · ${widget.scale.title}', style: _mutedText),
          const SizedBox(height: 8),
          HelpHeading('${widget.score} из ${widget.scale.maxScore} баллов'),
          if (widget.scale.severity(widget.score) case final severity?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                severity,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          if (widget.impact case final impact?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Трудности в повседневной жизни · ${impact.toLowerCase()}',
                style: _mutedText,
              ),
            ),
          FutureBuilder<Draft?>(
            future: _previous,
            builder: (context, snapshot) {
              final previous = snapshot.data;
              if (previous == null) return const SizedBox.shrink();
              final date = DateFormat.yMMMd('ru')
                  .format(previous.createdAt.toLocal());
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Предыдущий результат · $date · ${previous.answer('score')}/${widget.scale.maxScore}',
                  style: _mutedText,
                ),
              );
            },
          ),
          Text(
            widget.scale.interpretation(widget.score),
            style: const TextStyle(fontSize: 16, height: 1.4),
          ),
          if (widget.scale.scoreGuide case final guide?) ...[
            const SizedBox(height: 12),
            Text(guide, style: _mutedText),
          ],
        ],
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () => openHelpPage(
          context,
          PracticeLibrary(store: widget.store, concern: widget.scale.concern),
        ),
        child: const Text(
          'Посмотреть подходящие практики',
          textAlign: TextAlign.center,
        ),
      ),
      if (_saved)
        Semantics(
          liveRegion: true,
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Результат сохранён в «Моих записях».'),
          ),
        )
      else
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton(
            onPressed: _saving ? null : _save,
            child: Text(
              _saving
                  ? 'Сохраняем…'
                  : widget.replaceEntry == null
                  ? 'Сохранить балл на устройстве'
                  : 'Заменить сохранённый результат',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      if (_saved && widget.savedEntry != null)
        HelpLink('Исправить результат', 'Ответить на вопросы заново', _edit),
      if (_error)
        Semantics(
          liveRegion: true,
          child: const Text('Не удалось сохранить балл. Попробуйте ещё раз.'),
        ),
      if (!widget.needsSupport) const SupportLink(),
      HelpLink(
        'Об опроснике',
        null,
        () => openHelpPage(
          context,
          HelpPage(
            title: widget.scale.id,
            children: [
              const HelpHeading('Об опроснике'),
              Text(widget.scale.sourceNote),
              const SizedBox(height: 8),
              SelectableText(widget.scale.source),
              if (widget.scale.study case final study?) ...[
                const SizedBox(height: 8),
                SelectableText(study),
              ],
            ],
          ),
        ),
        showDivider: false,
      ),
    ],
  );
}

class _PhqSupport extends StatelessWidget {
  const _PhqSupport();

  @override
  Widget build(BuildContext context) => const _ScreeningPanel(
    children: [
      Text(
        'Если вас посещали мысли о смерти или самоповреждении, как можно скорее обсудите их со специалистом.',
        style: TextStyle(fontSize: 16, height: 1.4),
      ),
      SupportLink(),
    ],
  );
}

class _ScreeningPanel extends StatelessWidget {
  const _ScreeningPanel({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: FieldColors.surface,
    shape: _cardShape,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );
}
