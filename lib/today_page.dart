import 'package:material_ui/material_ui.dart';

import 'emotion_pages.dart';
import 'help_layout.dart';
import 'home_preferences.dart';
import 'self_care_pages.dart';
import 'theme.dart';

const momentHelpTitle = 'Помощь в моменте';
const settingsTitle = 'Настройки';

class TodayPage extends StatelessWidget {
  const TodayPage({
    super.key,
    required this.onEmotion,
    required this.onCare,
    required this.onHelp,
    required this.onWrite,
    required this.onSettings,
    required this.onCatalog,
    required this.modules,
    required this.writeLabel,
    this.introduction,
    this.plan,
    this.followUp,
  });

  final VoidCallback onEmotion;
  final VoidCallback onCare;
  final VoidCallback onHelp;
  final VoidCallback onWrite;
  final VoidCallback onSettings;
  final VoidCallback onCatalog;
  final List<HomeModule> modules;
  final Widget? introduction;
  final String writeLabel;
  final Widget? plan;
  final Widget? followUp;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: const Text('Сегодня', style: FieldType.heading),
              ),
            ),
            IconButton(
              tooltip: settingsTitle,
              onPressed: onSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final module in modules)
                ...[
                  switch (module) {
                    HomeModule.emotions => _quick(emotionAddLabel, Icons.mood_outlined, onEmotion),
                    HomeModule.care => _quick(careAddLabel, Icons.favorite_border_rounded, onCare),
                    HomeModule.help => HelpLink(momentHelpTitle, null, onHelp),
                    HomeModule.plan => plan ?? const SizedBox.shrink(),
                    HomeModule.journal => HelpLink(writeLabel, null, onWrite, showDivider: false),
                    HomeModule.continuation => followUp ?? const SizedBox.shrink(),
                    HomeModule.catalog => HelpLink('Каталог и избранное', null, onCatalog),
                  },
                  const SizedBox(height: 4),
                ],
              if (modules.every((module) =>
                  (module == HomeModule.plan && plan == null) ||
                  (module == HomeModule.continuation && followUp == null)))
                HelpLink('Настроить главный экран', 'Добавьте нужные инструменты', onSettings),
              ?introduction,
            ],
          ),
        ),
      ),
    ],
  );

  Widget _quick(String label, IconData icon, VoidCallback onTap) => Material(
    color: FieldColors.accentSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
      side: BorderSide(color: FieldColors.accentLine),
    ),
    clipBehavior: Clip.antiAlias,
    child: _QuickAction(label: label, icon: icon, onTap: onTap),
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 60,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    leading: Icon(icon, color: FieldColors.accent),
    title: Text(label),
    onTap: onTap,
  );
}

class TodayPlanCard extends StatelessWidget {
  const TodayPlanCard({
    super.key,
    required this.step,
    required this.moment,
    required this.completed,
    required this.onCalendar,
    this.onStart,
    this.onMark,
    this.onMove,
    this.paused = false,
  });

  final String step;
  final String moment;
  final bool completed;
  final bool paused;
  final VoidCallback onCalendar;
  final VoidCallback? onStart;
  final VoidCallback? onMark;
  final VoidCallback? onMove;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: FieldColors.surface,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Личный план',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          if (moment.isNotEmpty) Text(moment),
          Text(step),
          if (paused) const Text('План на паузе'),
          if (completed) const Text('Шаг выполнен'),
          Wrap(
            spacing: 8,
            children: [
              if (onStart != null)
                FilledButton(onPressed: onStart, child: const Text('Начать')),
              if (onMark != null)
                TextButton(onPressed: onMark, child: const Text('Уже сделал')),
              if (onMove != null)
                TextButton(onPressed: onMove, child: const Text('Перенести')),
              TextButton(onPressed: onCalendar, child: const Text('Календарь')),
            ],
          ),
        ],
      ),
    ),
  );
}
