import 'package:material_ui/material_ui.dart';

import 'draft.dart';
import 'help_layout.dart';
import 'practices.dart';

class PracticeReview extends StatelessWidget {
  const PracticeReview({
    super.key,
    required this.practice,
    required this.entry,
    this.onRepeat,
    this.onEdit,
  });
  final Practice practice;
  final Draft entry;
  final VoidCallback? onRepeat;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => HelpPage(
    title: 'Завершённая практика',
    children: [
      Text(practice.method),
      HelpHeading(practice.title),
      const Text('Сохранено в «Моих записях».'),
      if (practiceOutcomes[entry.answer('outcome')] case final outcome?)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('После практики'),
          subtitle: Text(outcome),
        ),
      for (final step in practice.steps.where(
        (s) => entry.answer(s.key).isNotEmpty,
      ))
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(step.question),
          subtitle: Text(entry.answer(step.key)),
        ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Закрыть'),
      ),
      if (onEdit != null)
        TextButton(onPressed: onEdit, child: const Text('Изменить запись')),
      if (onRepeat != null)
        TextButton(
          onPressed: onRepeat,
          child: const Text('Попробовать ещё раз'),
        ),
    ],
  );
}
