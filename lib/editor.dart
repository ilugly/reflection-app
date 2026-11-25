import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'copy.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'theme.dart';

class ThoughtEditor extends StatefulWidget {
  const ThoughtEditor({super.key, required this.store, required this.draft});

  final DraftStore store;
  final Draft? draft;

  @override
  State<ThoughtEditor> createState() => _ThoughtEditorState();
}

class _ThoughtEditorState extends State<ThoughtEditor> {
  late Draft? _saved = widget.draft;
  late final _text = TextEditingController(text: _saved?.situation);
  Future<void>? _writer;
  bool _failed = false;
  bool _leaving = false;
  bool _showExample = false;

  bool get _needsWrite =>
      _text.text.trim().isNotEmpty && _text.text != _saved?.situation;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  // Start on the first edit. While one write is pending, keep only the latest
  // input. The next write always follows the previous acknowledgement.
  void _save() {
    setState(() {
      _failed = false;
      if (_needsWrite) _writer ??= Future.microtask(_writeLatest);
    });
  }

  Future<void> _writeLatest() async {
    try {
      while (mounted && _needsWrite) {
        final value = _text.text;
        final draft = _saved?.withSituation(value) ?? Draft.start(value);
        try {
          await widget.store.write(draft);
          _saved = draft;
        } catch (_) {
          if (!mounted || _text.text == value) {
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

  Future<void> _leave() async {
    if (_leaving || _failed) return;
    setState(() => _leaving = true);
    await _writer;
    if (!mounted) return;
    if (_failed) {
      setState(() => _leaving = false);
      return;
    }
    Navigator.of(context).pop();
  }

  void _restore() {
    final previous = _saved!.situation;
    _text.value = TextEditingValue(
      text: previous,
      selection: TextSelection.collapsed(offset: previous.length),
    );
    _save();
  }

  bool get _hasClearedText => _saved != null && _text.text.trim().isEmpty;

  String get _status {
    if (_failed) return EditorCopy.saveError;
    if (_writer != null) return EditorCopy.saving;
    if (_hasClearedText) return EditorCopy.blank;
    return _saved == null ? EditorCopy.local : EditorCopy.saved;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: _writer == null && !_failed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: EditorCopy.back,
                      icon: const Icon(Icons.arrow_back),
                      onPressed: _leaving ? null : _leave,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Semantics(
                    header: true,
                    child: const Text(
                      EditorCopy.question,
                      style: TextStyle(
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
                    onChanged: (_) => _save(),
                    decoration: const InputDecoration(
                      hintText: EditorCopy.hint,
                      border: OutlineInputBorder(),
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
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        EditorCopy.example,
                        style: TextStyle(
                          color: FieldColors.muted,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _leaving || _failed ? null : _leave,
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
