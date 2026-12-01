import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'daily_editor.dart';
import 'daily_history.dart';
import 'daily_record.dart';
import 'history_error.dart';
import 'self_care_record.dart';
import 'self_care_store.dart';

const careAddLabel = 'Добавить действие заботы';
const careHistoryTitle = 'Забота о себе';
const careGoalTitle = 'Дневной ориентир';

Widget careHistory(CareStore store) => DailyHistory<CareRecord>(
  title: careHistoryTitle,
  addLabel: careAddLabel,
  emptyLabel: 'Здесь появятся действия заботы о себе.',
  load: () async {
    final journal = await store.read();
    return [
      for (final entry in journal.entries)
        (
          entry: entry,
          title: journal.labelFor(entry.categoryId),
          detail: entry.note.isEmpty ? null : entry.note,
        ),
    ];
  },
  editor: (entry) => CareEditor(store: store, entry: entry),
);

class _CareReader extends StatefulWidget {
  const _CareReader({
    required this.store,
    required this.title,
    required this.builder,
  });

  final CareStore store;
  final String title;
  final Widget Function(BuildContext, CareJournal) builder;

  @override
  State<_CareReader> createState() => _CareReaderState();
}

class _CareReaderState extends State<_CareReader> {
  late Future<CareJournal> _journal = widget.store.read();

  void _reload() {
    final journal = widget.store.read();
    setState(() {
      _journal = journal;
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _journal,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        return widget.builder(context, snapshot.requireData);
      }
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: SafeArea(
          child: snapshot.hasError
              ? HistoryLoadError(onRetry: _reload)
              : const Center(child: CircularProgressIndicator()),
        ),
      );
    },
  );
}

class CareEditor extends StatelessWidget {
  const CareEditor({super.key, required this.store, this.entry});

  final CareStore store;
  final CareRecord? entry;

  @override
  Widget build(BuildContext context) => _CareReader(
    store: store,
    title: entry == null ? careAddLabel : careHistoryTitle,
    builder: (_, journal) =>
        _CareForm(store: store, journal: journal, entry: entry),
  );
}

class _CareForm extends StatefulWidget {
  const _CareForm({required this.store, required this.journal, this.entry});

  final CareStore store;
  final CareJournal journal;
  final CareRecord? entry;

  @override
  State<_CareForm> createState() => _CareFormState();
}

class _CareFormState extends State<_CareForm> {
  static const _new = 'new_category';
  late final _categoryName = TextEditingController();
  late final _note = TextEditingController(text: widget.entry?.note);
  late final _thanks = TextEditingController(text: widget.entry?.gratitude);
  late String? _categoryId = widget.entry?.categoryId;
  late final _stamp = widget.entry?.stamp ?? DailyStamp.start(DateTime.now());

  @override
  void dispose() {
    _categoryName.dispose();
    _note.dispose();
    _thanks.dispose();
    super.dispose();
  }

  Future<void> _save() => widget.store.save(
    CareRecord(
      stamp: _stamp,
      categoryId: _categoryId!,
      note: _note.text.trim(),
      gratitude: _thanks.text.trim(),
    ),
    newCategory: _categoryId == _new ? _categoryName.text : null,
  );

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final journal = widget.journal;
    final canSave =
        _categoryId != null &&
        (_categoryId != _new || _categoryName.text.trim().isNotEmpty);
    return DailyEditor(
      title: entry == null ? careAddLabel : careHistoryTitle,
      save: canSave ? _save : null,
      delete: entry == null ? null : () => widget.store.remove(entry.stamp.id),
      deleteTitle: entry == null ? null : journal.labelFor(entry.categoryId),
      children: [
        const Text('Что вы сделали для себя?'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (id, label) in [
              for (final action in CareAction.values) (action.id, action.label),
              for (final category in journal.customCategories)
                (category.id, category.label),
              (_new, 'Своя категория'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: _categoryId == id,
                onSelected: (selected) =>
                    setState(() => _categoryId = selected ? id : null),
              ),
          ],
        ),
        if (_categoryId == _new)
          TextField(
            controller: _categoryName,
            onChanged: (_) => setState(() {}),
            maxLength: 60,
            decoration: const InputDecoration(labelText: 'Название категории'),
          ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Добавить детали'),
          initiallyExpanded:
              entry != null &&
              (entry.note.isNotEmpty || entry.gratitude.isNotEmpty),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Заметка'),
              minLines: 1,
              maxLines: 4,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _thanks,
              decoration: const InputDecoration(
                labelText: 'Благодарность себе',
              ),
              minLines: 1,
              maxLines: 4,
            ),
          ],
        ),
        if (journal.dailyGoal case final goal? when entry == null)
          Text(
            'Сегодня действий · ${journal.countOn(DateTime.now())}\nОриентир · $goal',
          ),
      ],
    );
  }
}

class CareSettings extends StatelessWidget {
  const CareSettings({super.key, required this.store});

  final CareStore store;

  @override
  Widget build(BuildContext context) => _CareReader(
    store: store,
    title: careGoalTitle,
    builder: (_, journal) =>
        _CareGoalForm(store: store, initial: journal.dailyGoal),
  );
}

class _CareGoalForm extends StatefulWidget {
  const _CareGoalForm({required this.store, required this.initial});

  final CareStore store;
  final int? initial;

  @override
  State<_CareGoalForm> createState() => _CareGoalFormState();
}

class _CareGoalFormState extends State<_CareGoalForm> {
  late bool _enabled = widget.initial != null;
  late final _goal = TextEditingController(text: '${widget.initial ?? 1}');

  @override
  void dispose() {
    _goal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goal = _enabled ? int.tryParse(_goal.text) : null;
    final valid = !_enabled || (goal != null && goal >= 1 && goal <= 99);
    return DailyEditor(
      title: careGoalTitle,
      save: valid ? () => widget.store.setDailyGoal(goal) : null,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Показывать ориентир'),
          value: _enabled,
          onChanged: (enabled) => setState(() => _enabled = enabled),
        ),
        if (_enabled)
          TextField(
            controller: _goal,
            decoration: const InputDecoration(
              labelText: 'Действий в день (1–99)',
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 2,
            onChanged: (_) => setState(() {}),
          ),
      ],
    );
  }
}
