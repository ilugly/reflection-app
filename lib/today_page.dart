import 'package:material_ui/material_ui.dart';

import 'emotion_pages.dart';
import 'point_field.dart';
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
    required this.writeLabel,
    this.recommendation,
    this.plan,
    this.followUp,
  });

  final VoidCallback onEmotion;
  final VoidCallback onCare;
  final VoidCallback onHelp;
  final VoidCallback onWrite;
  final VoidCallback onSettings;
  final String writeLabel;
  final Widget? recommendation;
  final Widget? plan;
  final Widget? followUp;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 16, 0),
        child: Row(
          children: [
            const Icon(Icons.circle, size: 8, color: FieldColors.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Сегодня',
                style: Theme.of(context).textTheme.titleMedium,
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
        child: LayoutBuilder(
          builder: (context, bounds) {
            final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
            final fieldHeight = largeText
                ? (bounds.maxHeight * .18).clamp(60.0, 120.0)
                : (bounds.maxHeight * .31).clamp(100.0, 220.0);
            final headingSize = largeText
                ? 26.0
                : (bounds.maxWidth * .115).clamp(32.0, 46.0);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PointFieldArt(height: fieldHeight),
                  const SizedBox(height: 8),
                  Semantics(
                    header: true,
                    child: Text(
                      'С чего начнём?',
                      style: FieldType.heading.copyWith(fontSize: headingSize),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (recommendation case final card?) ...[
                    card,
                    const SizedBox(height: 16),
                  ],
                  _TodaySurface(
                    accented: recommendation == null,
                    child: Column(
                      children: [
                        _TodayAction(
                          emotionAddLabel,
                          Icons.mood_outlined,
                          onEmotion,
                        ),
                        const _TodayDivider(),
                        _TodayAction(
                          momentHelpTitle,
                          Icons.spa_outlined,
                          onHelp,
                        ),
                        const _TodayDivider(),
                        if (followUp case final continuation?) ...[
                          continuation,
                          const _TodayDivider(),
                        ],
                        _TodayAction(writeLabel, Icons.edit_outlined, onWrite),
                        const _TodayDivider(),
                        _TodayAction(
                          careAddLabel,
                          Icons.favorite_border_rounded,
                          onCare,
                        ),
                      ],
                    ),
                  ),
                  if (plan case final card?) ...[
                    const SizedBox(height: 16),
                    card,
                  ],
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
}

class TodayRecommendation extends StatelessWidget {
  const TodayRecommendation({
    super.key,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _TodaySurface(
    accented: true,
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Первый шаг для вас',
            style: TextStyle(color: FieldColors.accent, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(detail, style: const TextStyle(color: FieldColors.muted)),
      ),
      trailing: const Icon(
        Icons.arrow_forward_rounded,
        color: FieldColors.accent,
        size: 20,
      ),
    ),
  );
}

class _TodaySurface extends StatelessWidget {
  const _TodaySurface({required this.child, required this.accented});

  final Widget child;
  final bool accented;

  @override
  Widget build(BuildContext context) => Material(
    color: accented ? FieldColors.accentSurface : FieldColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(16)),
      side: BorderSide(
        color: accented ? FieldColors.accentLine : FieldColors.line,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

class _TodayAction extends StatelessWidget {
  const _TodayAction(this.label, this.icon, this.onTap);

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 52,
    minLeadingWidth: 24,
    horizontalTitleGap: 12,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    leading: Icon(icon, size: 22, color: FieldColors.muted),
    title: Text(label),
    trailing: const Icon(
      Icons.arrow_forward_rounded,
      color: FieldColors.accent,
      size: 18,
    ),
    onTap: onTap,
  );
}

class _TodayDivider extends StatelessWidget {
  const _TodayDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 16, endIndent: 16);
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
