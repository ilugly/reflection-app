import 'package:material_ui/material_ui.dart';

import 'copy.dart';
import 'journal_history.dart';
import 'theme.dart';

class WeeklyJournalCount extends StatelessWidget {
  const WeeklyJournalCount({
    super.key,
    required this.snapshot,
    required this.onRetry,
  });

  final Future<JournalSnapshot>? snapshot;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: snapshot,
    builder: (context, result) {
      final data = result.data;
      final count = data
          ?.filter(JournalType.all, JournalPeriod.week, DateTime.now())
          .length;
      return Card(
        margin: EdgeInsets.zero,
        color: FieldColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Записей за 7 дней'),
              if (data == null && !result.hasError)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                )
              else if (result.hasError || data!.hasReadError) ...[
                const Text('Не удалось подсчитать записи.'),
                TextButton(
                  onPressed: onRetry,
                  child: const Text(EditorCopy.retry),
                ),
              ] else
                Text('$count', style: FieldType.heading),
            ],
          ),
        ),
      );
    },
  );
}
