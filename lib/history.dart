import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'conversation_review.dart';
import 'copy.dart';
import 'daily_editor.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'emotion_pages.dart';
import 'emotion_store.dart';
import 'entry_page.dart';
import 'focus_scenario_pages.dart';
import 'focus_scenarios.dart';
import 'history_copy.dart';
import 'history_error.dart';
import 'journal_history.dart';
import 'screeners.dart';
import 'self_care_pages.dart';
import 'self_care_store.dart';
import 'theme.dart';

class EntryHistory extends StatefulWidget {
  const EntryHistory({
    super.key,
    required this.store,
    this.emotionStore,
    this.careStore,
    this.openActivityPlan,
  });

  final DraftStore store;
  final EmotionStore? emotionStore;
  final CareStore? careStore;
  final OpenActivityPlan? openActivityPlan;

  @override
  State<EntryHistory> createState() => _EntryHistoryState();
}

class _EntryHistoryState extends State<EntryHistory> {
  late final _history = JournalHistory(
    drafts: widget.store,
    emotions: widget.emotionStore,
    care: widget.careStore,
  );
  late Future<JournalSnapshot> _entries = _history.read();
  late final AppLifecycleListener _lifecycle;
  JournalType _type = JournalType.all;
  JournalPeriod _period = JournalPeriod.all;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!_busy) _reload();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _reload() {
    final entries = _history.read();
    setState(() {
      _entries = entries;
    });
  }

  Future<void> _edit(JournalEntry? entry) async {
    if (_busy) return;
    setState(() => _busy = true);
    await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) => switch (entry) {
          EmotionJournalEntry(:final entry) => EmotionEditor(
            store: widget.emotionStore!,
            entry: entry,
          ),
          CareJournalEntry(:final entry) => CareEditor(
            store: widget.careStore!,
            entry: entry,
          ),
          DraftJournalEntry(:final entry) => entryPage(
            widget.store,
            entry,
            HomeCopy.entries,
            openActivityPlan: widget.openActivityPlan,
          ),
          null => entryPage(widget.store, null, HomeCopy.entries),
        },
      ),
    );
    if (!mounted) return;
    _busy = false;
    _reload();
  }

  Future<void> _delete(JournalEntry entry) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!await confirmRecordDeletion(context, entry.title)) return;
      await switch (entry) {
        DraftJournalEntry() => widget.store.remove(entry.id),
        EmotionJournalEntry() => widget.emotionStore!.remove(entry.id),
        CareJournalEntry() => widget.careStore!.remove(entry.id),
      };
      if (mounted) _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(HistoryCopy.deleteError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _draftDetail(Draft entry) {
    final scale = Screener.byId(entry.activityId);
    return switch ((scale, entry.activityId)) {
      (final scale?, _) =>
        '${scale.id} · ${entry.answer('score')}/${scale.maxScore}',
      (_, ConversationReview.activityId) =>
        entry.answer(ConversationReview.observedKey).isEmpty
            ? 'Добавить итог разговора'
            : 'Итог разговора',
      _ when awaitsScenarioResult(entry) => 'Добавить итог практики',
      _ => entry.completed ? HistoryCopy.finished : HistoryCopy.draft,
    };
  }

  Widget _row(JournalEntry entry) {
    final date = DateFormat.yMMMd('ru').format(entry.day);
    final detail = switch (entry) {
      DraftJournalEntry(:final entry) => _draftDetail(entry),
      EmotionJournalEntry(:final entry) => entry.contextLabel,
      CareJournalEntry() => null,
    };
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 5),
          onTap: _busy ? null : () => _edit(entry),
          title: Text(
            entry.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            [date, entry.type.label, ?detail].join(' · '),
            style: const TextStyle(color: FieldColors.muted),
          ),
          trailing: IconButton(
            tooltip: HistoryCopy.delete,
            onPressed: _busy ? null : () => _delete(entry),
            icon: const Icon(Icons.delete_outline),
          ),
        ),
        const Divider(height: 1, color: FieldColors.line),
      ],
    );
  }

  Widget _filters() => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      _FilterMenu(
        tooltip: 'Тип записи',
        selection: _type,
        options: JournalType.values,
        labelOf: (type) => type.label,
        onSelected: (type) => setState(() => _type = type),
      ),
      _FilterMenu(
        tooltip: 'Период',
        selection: _period,
        options: JournalPeriod.values,
        labelOf: (period) => period.label,
        onSelected: (period) => setState(() => _period = period),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(HomeCopy.entries)),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: FutureBuilder(
            future: _entries,
            builder: (context, snapshot) {
              final data = snapshot.data;
              if (data == null ||
                  (snapshot.connectionState == ConnectionState.waiting &&
                      data.entries.isEmpty)) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!data.hasReadableSource) {
                return HistoryLoadError(onRetry: _reload);
              }
              final visible = data
                  .filter(_type, _period, DateTime.now())
                  .toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                          sliver: SliverList.list(
                            children: [
                              _filters(),
                              if (visible.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Text(
                                    data.entries.isEmpty ? HistoryCopy.empty : 'За выбранный период и тип записей нет.',
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          sliver: SliverList.builder(
                            itemCount: visible.length,
                            itemBuilder: (_, index) => _row(visible[index]),
                          ),
                        ),
                        if (data.hasReadError)
                          SliverPadding(
                            padding: const EdgeInsets.all(24),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Часть записей недоступна.'),
                                  TextButton(
                                    onPressed: _reload,
                                    child: const Text(EditorCopy.retry),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: FilledButton(
                      onPressed: _busy ? null : () => _edit(null),
                      child: const Text(HomeCopy.write),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({
    required this.tooltip,
    required this.selection,
    required this.options,
    required this.labelOf,
    required this.onSelected,
  });

  final String tooltip;
  final T selection;
  final List<T> options;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<T>(
    tooltip: tooltip,
    initialValue: selection,
    onSelected: onSelected,
    itemBuilder: (context) => [
      for (final option in options)
        PopupMenuItem(value: option, child: Text(labelOf(option))),
    ],
    child: DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(side: BorderSide(color: FieldColors.line)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(labelOf(selection))),
              const Icon(Icons.expand_more_rounded, size: 20),
            ],
          ),
        ),
      ),
    ),
  );
}
