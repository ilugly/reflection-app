import 'package:material_ui/material_ui.dart';

import 'copy.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'editor.dart';
import 'help_layout.dart';
import 'practices.dart';
import 'practice_review.dart';

class PracticeLibrary extends StatelessWidget {
  const PracticeLibrary({
    super.key,
    required this.store,
    required this.concern,
  });
  final DraftStore store;
  final Concern concern;

  @override
  Widget build(BuildContext context) => HelpPage(
    title: 'Практики КПТ',
    children: [
      HelpHeading(concern.label),
      for (final practice in practices.where(
        (p) => p.concerns.contains(concern),
      ))
        HelpLink(
          practice.title,
          practice.description,
          () => openHelpPage(
            context,
            PracticeDetail(store: store, practice: practice),
          ),
        ),
    ],
  );
}

class PracticeDetail extends StatelessWidget {
  const PracticeDetail({
    super.key,
    required this.store,
    required this.practice,
    this.entry,
  });
  final DraftStore store;
  final Practice practice;
  final Draft? entry;
  @override
  Widget build(BuildContext context) {
    final route = MaterialPageRoute<void>(
      builder: (_) => ThoughtEditor(
        store: store,
        draft: null,
        practice: practice,
        exitLabel: 'Закрыть практику',
      ),
    );
    if (entry case final saved?) {
      return PracticeReview(
        practice: practice,
        entry: saved,
        onEdit: () async {
          final navigator = Navigator.of(context);
          await navigator.push<void>(
            MaterialPageRoute(
              builder: (_) => ThoughtEditor(
                store: store,
                draft: saved,
                practice: practice,
                exitLabel: HomeCopy.entries,
              ),
            ),
          );
          if (context.mounted) navigator.pop();
        },
        onRepeat: () async {
          final navigator = Navigator.of(context);
          await navigator.push(route);
          if (context.mounted) navigator.pop();
        },
      );
    }
    return HelpPage(
      title: 'Практика КПТ',
      children: [
        Text(practice.method),
        HelpHeading(practice.title),
        Text(practice.description, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 16),
        const Text(
          'Можно пройти шаги мысленно или оставить заметки. Ваши заметки и пройденные шаги сохраняются на этом устройстве.',
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pushReplacement<void, void>(route),
          child: const Text('Начать практику'),
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Об этой технике'),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SelectableText(
                'По материалам NHS Every Mind Matters.\n${practice.source}',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
