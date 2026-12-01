import 'package:material_ui/material_ui.dart';

import 'daily_editor.dart';
import 'daily_history.dart';
import 'daily_record.dart';
import 'emotion_record.dart';
import 'emotion_store.dart';

const emotionAddLabel = 'Отметить состояние';
const emotionHistoryTitle = 'Дневник эмоций';

Widget emotionHistory(EmotionStore store) => DailyHistory<EmotionRecord>(
  title: emotionHistoryTitle,
  addLabel: emotionAddLabel,
  emptyLabel: 'Здесь появятся отметки состояния.',
  load: () async => [
    for (final entry in await store.list())
      (entry: entry, title: entry.title, detail: entry.contextLabel),
  ],
  editor: (entry) => EmotionEditor(store: store, entry: entry),
);

class EmotionEditor extends StatefulWidget {
  const EmotionEditor({super.key, required this.store, this.entry});

  final EmotionStore store;
  final EmotionRecord? entry;

  @override
  State<EmotionEditor> createState() => _EmotionEditorState();
}

class _EmotionEditorState extends State<EmotionEditor> {
  late final _emotions = {...?widget.entry?.emotions};
  late final DailyStamp _stamp;
  late final _custom = TextEditingController(text: widget.entry?.customContext);
  late final _note = TextEditingController(text: widget.entry?.note);
  late int? _intensity = widget.entry?.intensity;
  late EmotionContext? _context = widget.entry?.context;

  @override
  void initState() {
    super.initState();
    // Capture the same ID and day for the whole editing session.
    _stamp = widget.entry?.stamp ?? DailyStamp.start(DateTime.now());
  }

  @override
  void dispose() {
    _custom.dispose();
    _note.dispose();
    super.dispose();
  }

  Widget _group(EmotionGroup group) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final emotion in Emotion.values.where((item) => item.group == group))
        FilterChip(
          label: Text(emotion.label),
          selected: _emotions.contains(emotion),
          onSelected: (selected) => setState(() {
            if (selected) {
              _emotions.add(emotion);
            } else {
              _emotions.remove(emotion);
            }
          }),
        ),
    ],
  );

  Future<void> _save() => widget.store.save(
    EmotionRecord(
      stamp: _stamp,
      emotions: _emotions,
      intensity: _intensity,
      context: _context,
      customContext: _context == EmotionContext.custom
          ? _custom.text.trim()
          : '',
      note: _note.text.trim(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final canSave =
        _emotions.isNotEmpty &&
        (_context != EmotionContext.custom || _custom.text.trim().isNotEmpty);
    final moreInitiallyOpen =
        entry?.emotions.any(
          (emotion) => emotion.group != EmotionGroup.familiar,
        ) ??
        false;
    return DailyEditor(
      title: entry == null ? emotionAddLabel : 'Отметка состояния',
      save: canSave ? _save : null,
      delete: entry == null ? null : () => widget.store.remove(entry.stamp.id),
      deleteTitle: entry?.title,
      children: [
        const Text('Что вы сейчас чувствуете? Можно выбрать несколько.'),
        const SizedBox(height: 8),
        _group(EmotionGroup.familiar),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          initiallyExpanded: moreInitiallyOpen,
          title: const Text('Больше эмоций'),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final group in EmotionGroup.values.skip(1)) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: Text(group.label),
              ),
              _group(group),
            ],
          ],
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          initiallyExpanded:
              entry?.intensity != null ||
              entry?.context != null ||
              (entry?.note.isNotEmpty ?? false),
          title: const Text('Добавить детали'),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Интенсивность (по желанию)'),
            Wrap(
              spacing: 8,
              children: [
                for (var level = 1; level <= 5; level++)
                  ChoiceChip(
                    label: Text('$level'),
                    selected: _intensity == level,
                    onSelected: (selected) =>
                        setState(() => _intensity = selected ? level : null),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Контекст (по желанию)'),
            Wrap(
              spacing: 8,
              children: [
                for (final value in EmotionContext.values)
                  ChoiceChip(
                    label: Text(value.label),
                    selected: _context == value,
                    onSelected: (selected) =>
                        setState(() => _context = selected ? value : null),
                  ),
              ],
            ),
            if (_context == EmotionContext.custom)
              TextField(
                controller: _custom,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Свой контекст'),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Заметка'),
              minLines: 1,
              maxLines: 4,
            ),
          ],
        ),
      ],
    );
  }
}
