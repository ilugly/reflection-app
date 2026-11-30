import 'package:material_ui/material_ui.dart';

import 'copy.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'help_layout.dart';
import 'theme.dart';

class ConversationReview extends StatefulWidget {
  const ConversationReview({super.key, required this.store, this.entry});

  static const activityId = 'conversation_review';
  static const expectationKey = 'expectation';
  static const observedKey = 'observed';
  static const title = 'Сравнение после разговора';

  final DraftStore store;
  final Draft? entry;

  @override
  State<ConversationReview> createState() => _ConversationReviewState();
}

class _ConversationReviewState extends State<ConversationReview> {
  String get _originalSubject {
    final subject = widget.entry?.situation;
    return subject == ConversationReview.title ? '' : subject ?? '';
  }

  String get _originalExpectation =>
      widget.entry?.answer(ConversationReview.expectationKey) ?? '';
  String get _originalObserved =>
      widget.entry?.answer(ConversationReview.observedKey) ?? '';

  late final _subject = TextEditingController(text: _originalSubject);
  late final _expectation = TextEditingController(text: _originalExpectation);
  late final _observed = TextEditingController(text: _originalObserved);
  Draft? _entry;
  bool _saving = false;
  bool _saveFailed = false;
  bool _confirming = false;

  bool get _changed =>
      _subject.text.trim() != _originalSubject ||
      _expectation.text.trim() != _originalExpectation ||
      _observed.text.trim() != _originalObserved;

  bool get _canSave =>
      !_saving &&
      _changed &&
      (_expectation.text.trim().isNotEmpty || _observed.text.trim().isNotEmpty);

  Future<void> _save() async {
    if (!_canSave) return;
    FocusScope.of(context).unfocus();
    final subject = _subject.text.trim();
    final title = subject.isEmpty ? ConversationReview.title : subject;
    final entry = _entry ??=
        widget.entry ??
        Draft.start(title, activityId: ConversationReview.activityId);
    final updated = entry
        .withSituation(title)
        .withAnswer(ConversationReview.expectationKey, _expectation.text.trim())
        .withAnswer(ConversationReview.observedKey, _observed.text.trim())
        .complete();
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await widget.store.write(updated);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveFailed = true;
        });
      }
      return;
    }
    if (mounted) Navigator.of(context).pop(widget.entry == null ? true : null);
  }

  Future<void> _confirmExit() async {
    if (_saving || _confirming) return;
    _confirming = true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выйти без сохранения?'),
        content: const Text('Введённый текст не сохранится.'),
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
    if (mounted && leave == true) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _subject.dispose();
    _expectation.dispose();
    _observed.dispose();
    super.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String hint, {
    int lines = 1,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(child: Text(label)),
      const SizedBox(height: 8),
      Semantics(
        label: label,
        child: TextField(
          controller: controller,
          readOnly: _saving,
          textCapitalization: TextCapitalization.sentences,
          enableIMEPersonalizedLearning: false,
          autocorrect: false,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 5,
          decoration: InputDecoration(hintText: hint),
          onChanged: (_) => setState(() {}),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: !_saving && !_changed,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _confirmExit();
    },
    child: HelpPage(
      title: 'Разговор',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_saveFailed) ...[
            Semantics(
              liveRegion: true,
              child: const Text(
                'Не удалось сохранить. Введённый текст остался здесь.',
              ),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton(
            onPressed: _canSave ? _save : null,
            child: Text(
              _saving
                  ? 'Сохраняем…'
                  : _saveFailed
                  ? EditorCopy.retry
                  : 'Сохранить в «Моих записях»',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
      children: [
        const HelpHeading(ConversationReview.title),
        const Text(
          'Можно сохранить ожидание сейчас и дописать итог позже в «Моих записях».',
          style: TextStyle(color: FieldColors.muted, height: 1.4),
        ),
        const SizedBox(height: 24),
        _field(_subject, 'О каком разговоре?', 'Например, о сроках'),
        const SizedBox(height: 16),
        _field(
          _expectation,
          'Чего я ожидал?',
          'Например, мне сразу откажут',
          lines: 2,
        ),
        const SizedBox(height: 16),
        _field(
          _observed,
          'Что произошло?',
          'Например, попросили уточнить сроки',
          lines: 2,
        ),
      ],
    ),
  );
}
