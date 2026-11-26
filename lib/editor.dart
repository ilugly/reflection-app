import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'copy.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'exercise.dart';
import 'theme.dart';

class ThoughtEditor extends StatefulWidget {
  const ThoughtEditor({
    super.key,
    required this.store,
    required this.draft,
    this.exitLabel = EditorCopy.back,
  });

  final DraftStore store;
  final Draft? draft;
  final String exitLabel;

  @override
  State<ThoughtEditor> createState() => _ThoughtEditorState();
}

class _ThoughtEditorState extends State<ThoughtEditor> {
  late Draft? _saved = widget.draft;
  late Draft? _edited = widget.draft;
  late final _text = TextEditingController(text: _edited?.situation);
  final _scroll = ScrollController();
  int _index = 0;
  Future<void>? _writer;
  bool _failed = false;
  bool _leaving = false;
  bool _showExample = false;

  ExerciseStep get _step => exerciseSteps[_index];
  bool get _isSituation => _step.key == Draft.situationKey;
  bool get _isLast => _index == exerciseSteps.length - 1;
  bool get _hasClearedText =>
      _isSituation && _edited != null && _text.text.trim().isEmpty;

  @override
  void dispose() {
    _scroll.dispose();
    _text.dispose();
    super.dispose();
  }

  void _onChange(String value) {
    if (!_isSituation || value.trim().isNotEmpty) {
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
    Navigator.of(context).pop();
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
    final canAdvance = !_leaving && !_failed;
    final canFinish = canAdvance && !_hasClearedText;
    return PopScope<void>(
      canPop: _index == 0 && _writer == null && !_failed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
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
                        tooltip: _isSituation
                            ? widget.exitLabel
                            : EditorCopy.previous,
                        icon: const Icon(Icons.arrow_back),
                        onPressed: _leaving ? null : _back,
                      ),
                      if (!_isSituation) ...[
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
                        EditorCopy.optional(_index, exerciseSteps.length - 1),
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
                        _text.text.trim().isEmpty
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
                  else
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
