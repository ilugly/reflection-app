import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'conversation_review.dart';
import 'copy.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'entry_page.dart';
import 'focus_scenario_pages.dart';
import 'focus_scenarios.dart';
import 'history_copy.dart';
import 'history_error.dart';
import 'screeners.dart';
import 'theme.dart';

class EntryHistory extends StatefulWidget {
  const EntryHistory({super.key, required this.store, this.openActivityPlan});

  final DraftStore store;
  final OpenActivityPlan? openActivityPlan;

  @override
  State<EntryHistory> createState() => _EntryHistoryState();
}

class _EntryHistoryState extends State<EntryHistory> {
  late Future<List<Draft>> _entries = widget.store.list();
  bool _busy = false;

  void _reload() {
    final entries = widget.store.list();
    setState(() {
      _entries = entries;
    });
  }

  Future<void> _edit(Draft? entry) async {
    if (_busy) return;
    setState(() => _busy = true);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => entryPage(
          widget.store,
          entry,
          HomeCopy.entries,
          openActivityPlan: widget.openActivityPlan,
        ),
      ),
    );
    if (!mounted) return;
    _busy = false;
    _reload();
  }

  Future<void> _delete(Draft entry) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(HistoryCopy.confirmTitle),
          content: Text(
            entry.situation,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(HistoryCopy.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(HistoryCopy.delete),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await widget.store.remove(entry.id);
        if (mounted) _reload();
      }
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

  Widget _row(Draft entry) {
    final date = DateFormat.yMMMd('ru').format(entry.updatedAt.toLocal());
    final scale = Screener.byId(entry.activityId);
    final state = switch ((scale, entry.activityId)) {
      (final scale?, _) =>
        '${scale.id} · ${entry.answer('score')}/${scale.maxScore}',
      (_, ConversationReview.activityId) =>
        entry.answer(ConversationReview.observedKey).isEmpty
            ? 'Добавить итог разговора'
            : 'Итог разговора',
      _ when awaitsScenarioResult(entry) => 'Добавить итог практики',
      _ => entry.completed ? HistoryCopy.finished : HistoryCopy.draft,
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 5),
      onTap: _busy ? null : () => _edit(entry),
      title: Text(
        entry.situation,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Text(
          '$date · $state',
          style: const TextStyle(color: FieldColors.muted),
        ),
      ),
      trailing: IconButton(
        tooltip: HistoryCopy.delete,
        onPressed: _busy ? null : () => _delete(entry),
        icon: const Icon(Icons.delete_outline),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(HomeCopy.entries)),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: FutureBuilder<List<Draft>>(
            future: _entries,
            builder: (context, snapshot) {
              if (snapshot.hasError &&
                  snapshot.connectionState == ConnectionState.done) {
                return HistoryLoadError(onRetry: _reload);
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final entries = snapshot.requireData;
              return Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: entries.isEmpty
                          ? const Center(
                              child: Text(
                                HistoryCopy.empty,
                                style: TextStyle(
                                  color: FieldColors.muted,
                                  fontSize: 18,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: entries.length,
                              itemBuilder: (_, i) => _row(entries[i]),
                              separatorBuilder: (_, _) => const Divider(
                                height: 1,
                                color: FieldColors.line,
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _busy ? null : () => _edit(null),
                      child: const Text(HomeCopy.write),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}
