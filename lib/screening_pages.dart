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
    Screener.mood || Screener.depressiveSymptoms => Icons.cloud_outlined,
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
        'Шкалы для взрослых, чтобы оценить своё состояние.',
        style: _mutedText,
      ),
      for (final (label, scales) in const [
        (
          'Тревога и настроение',
          [
            Screener.anxiety,
            Screener.mood,
            Screener.generalizedAnxiety,
            Screener.depressiveSymptoms,
          ],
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
      const SupportInfo(),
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
  const ScreeningForm({super.key, required this.store, required this.scale});
  final DraftStore store;
  final Screener scale;
  @override
  State<ScreeningForm> createState() => _ScreeningFormState();
}

class _ScreeningFormState extends State<ScreeningForm> {
  int _step = 0;
  late final _answers = List<int?>.filled(widget.scale.questions.length, null);
  void _next() {
    if (_answers[_step] == null) return;
    if (_step + 1 < _answers.length) {
      setState(() => _step++);
    } else {
      final score = widget.scale.score(_answers.cast<int>());
      Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute(
          builder: (_) => ScreeningResult(
            store: widget.store,
            scale: widget.scale,
            score: score,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => HelpPage(
    title: widget.scale.id,
    pageKey: ValueKey(_step),
    footer: FilledButton(
      onPressed: _answers[_step] == null ? null : _next,
      child: Text(
        _step == _answers.length - 1 ? 'Узнать результат' : 'Далее',
        textAlign: TextAlign.center,
      ),
    ),
    children: [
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
      const SizedBox(height: 16),
      _ScreeningPanel(
        children: [
          Text(widget.scale.instruction, style: _mutedText),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              widget.scale.questions[_step],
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
        groupValue: _answers[_step],
        onChanged: (value) => setState(() => _answers[_step] = value),
        child: Column(
          children: [
            for (final (index, option) in widget.scale.options.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: _answers[_step] == index
                      ? FieldColors.accentSurface
                      : FieldColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: _answers[_step] == index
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

class ScreeningResult extends StatefulWidget {
  const ScreeningResult({
    super.key,
    required this.store,
    required this.scale,
    required this.score,
    this.savedEntry,
  });
  final DraftStore store;
  final Screener scale;
  final int score;
  final Draft? savedEntry;
  @override
  State<ScreeningResult> createState() => _ScreeningResultState();
}

class _ScreeningResultState extends State<ScreeningResult> {
  late bool _saved = widget.savedEntry != null;
  bool _saving = false;
  bool _error = false;
  late final _record =
      widget.savedEntry ??
      Draft.start(
        widget.scale.title,
        activityId: widget.scale.id,
      ).withAnswer('score', widget.score.toString()).complete();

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

  Future<void> _save() async {
    if (_saving || _saved) return;
    setState(() {
      _saving = true;
      _error = false;
    });
    try {
      await widget.store.write(_record);
      if (mounted) setState(() => _saved = true);
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => HelpPage(
    title: 'Результат',
    children: [
      _ScreeningPanel(
        children: [
          Text('${widget.scale.id} · ${widget.scale.title}', style: _mutedText),
          const SizedBox(height: 8),
          HelpHeading('${widget.score} из ${widget.scale.maxScore} баллов'),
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
              _saving ? 'Сохраняем…' : 'Сохранить балл на устройстве',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      if (_error)
        Semantics(
          liveRegion: true,
          child: const Text('Не удалось сохранить балл. Попробуйте ещё раз.'),
        ),
      const SupportInfo(),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text('Об опроснике'),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.scale.sourceNote),
          const SizedBox(height: 8),
          SelectableText(widget.scale.source),
          if (widget.scale.study case final study?) ...[
            const SizedBox(height: 8),
            SelectableText(study),
          ],
        ],
      ),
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
