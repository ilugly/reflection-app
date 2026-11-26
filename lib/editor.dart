import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'copy.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'exercise.dart';
import 'theme.dart';
import 'practices.dart';
import 'practice_review.dart';

class ThoughtEditor extends StatefulWidget {
  const ThoughtEditor({
    super.key,
    required this.store,
    required this.draft,
    this.exitLabel = EditorCopy.back,
    this.practice,
  });

  final DraftStore store;
  final Draft? draft;
  final String exitLabel;
  final Practice? practice;

  @override
  State<ThoughtEditor> createState() => _ThoughtEditorState();
}

class _ThoughtEditorState extends State<ThoughtEditor> {
  late Draft? _saved = widget.draft;
  late Draft? _edited = widget.draft;
  late final _text = TextEditingController(text: _edited?.answer(_step.key));
  final _scroll = ScrollController();
  late int _index = _initialIndex();
  int _initialIndex() {
    if (widget.practice == null) return 0;
    final key = widget.draft?.answer('current_step');
    final index = _steps.indexWhere((step) => step.key == key);
    return index < 0 ? 0 : index;
  }

  Future<void>? _writer;
  bool _failed = false;
  bool _leaving = false;
  bool _showReview = false;
  bool _showExample = false;

  List<ExerciseStep> get _steps => widget.practice?.steps ?? exerciseSteps;
  ExerciseStep get _step => _steps[_index];
  Draft _practiceDraft() =>
      _edited ??
      Draft.start(widget.practice!.title, activityId: widget.practice!.id);
  bool get _isSituation => _step.key == Draft.situationKey;
  bool get _isLast => _index == _steps.length - 1;
  bool get _hasClearedText =>
      _isSituation && _edited != null && _text.text.trim().isEmpty;

  @override
  void dispose() {
    _scroll.dispose();
    _text.dispose();
    super.dispose();
  }

  void _onChange(String value) {
    if (widget.practice != null) {
      if (_edited != null || value.trim().isNotEmpty) {
        _edited = _practiceDraft().withAnswer(_step.key, value);
      }
    } else if (!_isSituation || value.trim().isNotEmpty) {
      _edited = _edited?.withAnswer(_step.key, value) ?? Draft.start(value);
    }
    _save();
  }

  // Start on the first edit. While one write is pending, keep only the latest
  // snapshot, including edits made on another step or completion of the entry.
  void _save() {
    setState(() {
      _failed = false;
      if (_edited != _saved) _writer ??= Future.microtask(_writeLatest);
    });
  }

  Future<void> _writeLatest() async {
    try {
      while (mounted && _edited != _saved) {
        final draft = _edited!;
        try {
          await widget.store.write(draft);
          _saved = draft;
        } catch (_) {
          if (_edited == draft) {
            _failed = true;
            break;
          }
        }
      }
    } finally {
      _writer = null;
      if (mounted) setState(() {});
    }
  }

  Future<void> _leave({bool complete = false}) async {
    if (_leaving || _failed) return;
    setState(() => _leaving = true);
    if (complete && _edited != null && !_edited!.completed) {
      _edited = _edited!.complete();
      _save();
    }
    await _writer;
    if (!mounted) return;
    if (_failed) {
      setState(() => _leaving = false);
      return;
    }
    if (complete && widget.practice != null) {
      setState(() => _showReview = true);
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _discardUnsaved() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Выйти без последних изменений?'),
        content: const Text(
          'Последние изменения не удалось записать на устройство.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Остаться'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
    if (mounted && discard == true) Navigator.pop(context);
  }

  void _setText(String value) {
    _text.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  void _goTo(int index) {
    if (_leaving) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _index = index;
      _showExample = false;
      _setText(_edited?.answer(_step.key) ?? '');
    });
    if (widget.practice != null) {
      _edited = _practiceDraft().withAnswer('current_step', _step.key);
      _save();
    }
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _back() {
    if (_index > 0) {
      _goTo(_index - 1);
    } else {
      unawaited(_leave());
    }
  }

  void _restore() {
    _setText(_edited!.situation);
    setState(() {});
  }

  String get _status {
    if (_failed) return EditorCopy.saveError;
    if (_writer != null) return EditorCopy.saving;
    if (_hasClearedText) return EditorCopy.blank;
    return _saved == null ? EditorCopy.local : EditorCopy.saved;
  }

  @override
  Widget build(BuildContext context) {
    if (_showReview) {
      return PracticeReview(practice: widget.practice!, entry: _saved!);
    }
    final canAdvance = !_leaving && !_failed;
    final canFinish = canAdvance && !_hasClearedText;
    return PopScope<void>(
      canPop:
          (widget.practice != null || _index == 0) &&
          _writer == null &&
          !_failed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (widget.practice != null) {
            unawaited(_leave());
          } else {
            _back();
          }
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: _index == 0
                            ? widget.exitLabel
                            : EditorCopy.previous,
                        icon: const Icon(Icons.arrow_back),
                        onPressed: _leaving ? null : _back,
                      ),
                      if (_index > 0) ...[
                        const Spacer(),
                        Flexible(
                          child: TextButton(
                            onPressed: canAdvance ? () => _leave() : null,
                            child: Text(widget.exitLabel),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (!_isSituation)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        widget.practice == null
                            ? EditorCopy.optional(_index, _steps.length - 1)
                            : '${widget.practice!.title} · шаг ${_index + 1} из ${_steps.length}',
                        style: const TextStyle(color: FieldColors.muted),
                      ),
                    ),
                  Semantics(
                    header: true,
                    child: Text(
                      _step.question,
                      style: const TextStyle(
                        fontSize: 36,
                        height: 1.12,
                        letterSpacing: -1.2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_step.guidance case final guidance?) ...[
                    Text(
                      guidance,
                      style: const TextStyle(fontSize: 18, height: 1.45),
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (widget.practice != null && _isLast) ...[
                    const Text('Как вы себя чувствуете после практики?'),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final outcome in practiceOutcomes.entries)
                          ChoiceChip(
                            label: Text(outcome.value),
                            selected: _edited?.answer('outcome') == outcome.key,
                            onSelected: _leaving
                                ? null
                                : (selected) {
                                    _edited = _practiceDraft().withAnswer(
                                      'outcome',
                                      selected ? outcome.key : '',
                                    );
                                    _save();
                                  },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _text,
                    readOnly: _leaving,
                    minLines: 3,
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    enableIMEPersonalizedLearning: false,
                    autocorrect: false,
                    onChanged: _onChange,
                    decoration: InputDecoration(
                      labelText: widget.practice == null
                          ? null
                          : 'Заметка по желанию',
                      hintText: _step.hint,
                      border: const OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _status,
                      style: const TextStyle(
                        fontSize: 14,
                        color: FieldColors.muted,
                        height: 1.45,
                      ),
                    ),
                  ),
                  if (_failed)
                    TextButton(
                      onPressed: _discardUnsaved,
                      child: const Text('Выйти без последних изменений'),
                    ),
                  if (_failed || _hasClearedText)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _failed ? _save : _restore,
                        child: Text(
                          _failed ? EditorCopy.retry : EditorCopy.restore,
                        ),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _showExample = !_showExample),
                      child: Text(
                        _showExample
                            ? EditorCopy.hideExample
                            : EditorCopy.exampleAction,
                      ),
                    ),
                  ),
                  if (_showExample)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _step.example,
                        style: const TextStyle(
                          color: FieldColors.muted,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (_isSituation && _edited != null)
                    OutlinedButton(
                      onPressed: canFinish ? () => _goTo(1) : null,
                      child: const Text(EditorCopy.details),
                    ),
                  if (!_isSituation && !_isLast)
                    FilledButton(
                      onPressed: canAdvance ? () => _goTo(_index + 1) : null,
                      child: Text(
                        widget.practice == null && _text.text.trim().isEmpty
                            ? EditorCopy.skip
                            : EditorCopy.next,
                      ),
                    ),
                  if (_isSituation || _isLast)
                    FilledButton(
                      onPressed: canFinish
                          ? () => _leave(complete: true)
                          : null,
                      child: const Text(EditorCopy.done),
                    )
                  else if (widget.practice == null)
                    TextButton(
                      onPressed: canFinish
                          ? () => _leave(complete: true)
                          : null,
                      child: const Text(EditorCopy.done),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
