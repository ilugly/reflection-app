import 'package:material_ui/material_ui.dart';

import 'copy.dart';
import 'draft_store.dart';
import 'focus_pages.dart';
import 'focus_scenario_pages.dart';
import 'focus_topics.dart';
import 'help_layout.dart';
import 'situation.dart';
import 'support.dart';
import 'today_page.dart';

class MomentHelpPage extends StatelessWidget {
  const MomentHelpPage({
    super.key,
    required this.store,
    required this.openActivityPlan,
  });

  final DraftStore store;
  final OpenActivityPlan openActivityPlan;

  @override
  Widget build(BuildContext context) => HelpPage(
    title: momentHelpTitle,
    children: [
      const HelpHeading(HomeCopy.question),
      FocusTopicGrid(
        topics: focusTopics.take(4),
        maxArtHeight: MediaQuery.sizeOf(context).height < 700 ? 64 : 128,
        onSelect: (topic) => openHelpPage(
          context,
          FocusDetail(
            store: store,
            topic: topic,
            openActivityPlan: openActivityPlan,
          ),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          OutlinedButton(
            onPressed: () => openHelpPage(
              context,
              FocusCatalog(store: store, openActivityPlan: openActivityPlan),
            ),
            child: const Text('Ещё темы'),
          ),
          OutlinedButton(
            onPressed: () => openHelpPage(
              context,
              FocusSurvey(store: store, openActivityPlan: openActivityPlan),
            ),
            child: const Text('Пройти опрос'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      for (final situation in Situation.values)
        HelpLink(
          situation.title,
          null,
          () => openHelpPage(
            context,
            SituationPage(store: store, situation: situation),
          ),
        ),
      HelpLink(
        'Раздражён сейчас',
        'Открыть фразу для паузы',
        () => openHelpPage(context, FocusPausePage(store: store)),
      ),
      const SupportLink(),
    ],
  );
}
