import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'daily_record.dart';
import 'help_layout.dart';
import 'history_error.dart';

class DailyHistory<T extends DailyRecord> extends StatefulWidget {
  const DailyHistory({
    super.key,
    required this.title,
    required this.addLabel,
    required this.emptyLabel,
    required this.load,
    required this.editor,
    required this.titleOf,
    this.detailOf,
  });

  final String title;
  final String addLabel;
  final String emptyLabel;
  final Future<List<T>> Function() load;
  final Widget Function(T?) editor;
  final String Function(T) titleOf;
  final String? Function(T)? detailOf;

  @override
  State<DailyHistory<T>> createState() => _DailyHistoryState<T>();
}

class _DailyHistoryState<T extends DailyRecord> extends State<DailyHistory<T>> {
  late Future<List<T>> _records = widget.load();

  void _reload() {
    final records = widget.load();
    setState(() {
      _records = records;
    });
  }

  Future<void> _edit(T? entry) async {
    final changed = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => widget.editor(entry)));
    if (mounted && changed == true) _reload();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _records,
    builder: (context, snapshot) {
      final records = snapshot.data ?? [];
      final rows = <Widget>[];
      // Group by recorded civil day even if time zones changed between entries.
      final byDay = <DateTime, List<T>>{};
      for (final entry in records) {
        (byDay[entry.stamp.day] ??= []).add(entry);
      }
      final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
      for (final day in days) {
        rows.add(
          Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(DateFormat.yMMMd('ru').format(day)),
            ),
          ),
        );
        for (final entry in byDay[day]!) {
          rows.add(
            HelpLink(
              widget.titleOf(entry),
              widget.detailOf?.call(entry),
              () => _edit(entry),
            ),
          );
        }
      }
      return HelpPage(
        title: widget.title,
        footer: FilledButton(
          onPressed: () => _edit(null),
          child: Text(widget.addLabel),
        ),
        children: [
          if (snapshot.hasError)
            HistoryLoadError(onRetry: _reload)
          else if (!snapshot.hasData)
            const Center(child: CircularProgressIndicator())
          else if (records.isEmpty)
            Text(widget.emptyLabel)
          else
            ...rows,
        ],
      );
    },
  );
}
