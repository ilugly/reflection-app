import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'draft.dart';
import 'draft_store.dart';
import 'help_layout.dart';
import 'practice_library.dart';
import 'screeners.dart';

class ScreeningList extends StatelessWidget {
  const ScreeningList({super.key, required this.store});
  final DraftStore store;

  @override
  Widget build(BuildContext context) => HelpPage(
    title: 'Проверить самочувствие',
    children: [
      const HelpHeading('Как прошли последние две недели?'),
      const Text(
        'Короткие опросники для взрослых помогают заметить симптомы и решить, о чём поговорить с врачом. Для постановки диагноза нужна индивидуальная оценка.',
      ),
      const SizedBox(height: 16),
      for (final scale in Screener.values)
        HelpLink(
          scale.title,
          '${scale.id} · 2 вопроса',
          () =>
              openHelpPage(context, ScreeningForm(store: store, scale: scale)),
        ),
      const SizedBox(height: 16),
      const Text(
        'Ответы остаются на экране до выхода из опросника. Итоговый балл можно сохранить отдельно.',
      ),
      const SupportInfo(),
    ],
  );
}

class SupportInfo extends StatelessWidget {
  const SupportInfo({super.key});
  @override
  Widget build(BuildContext context) => const ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text('Если помощь нужна сейчас'),
    children: [
      Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Text(
          'Если вы в непосредственной опасности или боитесь, что можете навредить себе, обратитесь в местную экстренную службу или ближайшее приёмное отделение. Если возможно, попросите человека рядом побыть с вами и помочь обратиться за помощью.',
        ),
      ),
    ],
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
    children: [
      Text('Вопрос ${_step + 1} из ${_answers.length}'),
      const SizedBox(height: 8),
      const Text('Как часто за последние две недели вас беспокоило следующее?'),
      HelpHeading(widget.scale.questions[_step]),
      RadioGroup<int>(
        groupValue: _answers[_step],
        onChanged: (value) => setState(() => _answers[_step] = value),
        child: Column(
          children: [
            for (var i = 0; i < Screener.frequencies.length; i++)
              RadioListTile<int>(
                contentPadding: EdgeInsets.zero,
                title: Text(Screener.frequencies[i]),
                value: i,
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _answers[_step] == null ? null : _next,
        child: Text(
          _step == _answers.length - 1 ? 'Узнать результат' : 'Далее',
        ),
      ),
      if (_step > 0)
        TextButton(
          onPressed: () => setState(() => _step--),
          child: const Text('Предыдущий вопрос'),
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
              entry.completed,
        )
        .firstOrNull;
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
    title: 'Результат опросника',
    children: [
      Text('${widget.scale.id} · ${widget.scale.title}'),
      HelpHeading('${widget.score} из 6 баллов'),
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
              'Предыдущий результат · $date · ${previous.answer('score')}/6',
            ),
          );
        },
      ),
      Text(
        widget.scale.interpretation(widget.score),
        style: const TextStyle(fontSize: 18, height: 1.4),
      ),
      const SizedBox(height: 12),
      const Text(
        'Порог для дополнительной оценки — 3 балла. Опросник отражает только два симптома за последние две недели.',
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: () => openHelpPage(
          context,
          PracticeLibrary(store: widget.store, concern: widget.scale.concern),
        ),
        child: const Text('Посмотреть подходящие практики'),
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
        OutlinedButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Сохраняем…' : 'Сохранить балл на устройстве'),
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
        children: [
          SelectableText(
            'Два пункта шкалы ${widget.scale == Screener.mood ? "PHQ-9" : "GAD-7"} в русской версии. Подсчёт коротких шкал описан в работе Kroenke и соавт. (2009).\nhttps://doi.org/10.1176/appi.psy.50.6.613',
          ),
        ],
      ),
    ],
  );
}
