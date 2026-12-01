import 'package:material_ui/material_ui.dart';

import 'focus_poster.dart';
import 'focus_topics.dart';
import 'point_field.dart';
import 'theme.dart';
import 'tool_catalog.dart';

enum _Step { welcome, area, topic, situation, result }

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    required this.name,
    required this.firstLaunch,
    required this.toolForChoice,
    required this.onSave,
    this.canClear = false,
  });

  final String name;
  final bool firstLaunch;
  final CatalogTool Function(FocusChoice) toolForChoice;
  final Future<void> Function(String?) onSave;
  final bool canClear;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late _Step _step = widget.firstLaunch ? _Step.welcome : _Step.area;
  FocusGroup? _group;
  FocusTopic? _topic;
  CatalogTool? _tool;
  bool _saving = false;
  bool _saveFailed = false;

  bool get _hasPrevious =>
      _step.index > (widget.firstLaunch ? _Step.welcome : _Step.area).index;

  void _goTo(_Step step) => setState(() {
    _step = step;
    _saveFailed = false;
  });

  void _back() => _goTo(_Step.values[_step.index - 1]);

  Future<void> _finish(String? toolId) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await widget.onSave(toolId);
      if (mounted && !widget.firstLaunch) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final welcome = _step == _Step.welcome;
    return PopScope(
      canPop: !_saving && !_hasPrevious,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving && _hasPrevious) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: LayoutBuilder(
                builder: (context, bounds) => Column(
                  children: [
                    if (!welcome) _header(),
                    Expanded(
                      child: SingleChildScrollView(
                        key: ValueKey(_step),
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _body(context, bounds.maxHeight),
                        ),
                      ),
                    ),
                    _footer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final result = _step == _Step.result;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 24, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Назад',
            onPressed: _saving
                ? null
                : _hasPrevious
                ? _back
                : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              result ? 'Ваша рекомендация' : 'Вопрос ${_step.index} из 3',
              style: const TextStyle(color: FieldColors.muted),
              semanticsLabel: result ? null : 'Вопрос ${_step.index} из трёх',
            ),
          ),
          ExcludeSemantics(
            child: Row(
              spacing: 4,
              children: [
                for (var i = 1; i <= 3; i++)
                  Container(
                    width: 14,
                    height: 2,
                    color: i <= _step.index
                        ? FieldColors.accent
                        : FieldColors.line,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, double height) {
    switch (_step) {
      case _Step.welcome:
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
        return [
          Row(
            spacing: 8,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: FieldColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
              Flexible(
                child: Text(
                  widget.name,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PointFieldArt(
            height: largeText ? 144 : (height * .38).clamp(144.0, 280.0),
          ),
          const SizedBox(height: 8),
          _title('Найдите свой первый шаг', size: largeText ? 32 : 46),
          _description(
            'Когда мысли ходят по кругу или дела наваливаются, бывает трудно понять, за что взяться.',
          ),
          const SizedBox(height: 12),
          _description(
            'Ответьте на три коротких вопроса. Подходящая практика будет ждать вас на главной.',
          ),
        ];
      case _Step.area:
        return [
          _title('Что сейчас даётся труднее?'),
          _description('Выберите то, что больше всего мешает в последние дни'),
          const SizedBox(height: 24),
          for (final group in FocusGroup.values)
            _choice(group.answer, () {
              _group = group;
              _goTo(_Step.topic);
            }),
        ];
      case _Step.topic:
        return [
          _title('В чём вы узнаёте себя?'),
          _description('Выберите ситуацию, которая ближе всего к вашей'),
          const SizedBox(height: 24),
          for (final topic in focusTopics.where(
            (topic) => topic.group == _group,
          ))
            _choice(topic.signal, () {
              _topic = topic;
              _goTo(_Step.situation);
            }, illustration: topic.illustration),
        ];
      case _Step.situation:
        final topic = _topic!;
        return [
          _title(topic.question),
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 228),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FocusArtwork(topic.illustration),
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final choice in topic.choices)
            _choice(choice.label, () {
              _tool = widget.toolForChoice(choice);
              _goTo(_Step.result);
            }),
        ];
      case _Step.result:
        final tool = _tool!;
        return [
          _title('С этого можно начать'),
          _description(
            'По вашим ответам мы подобрали практику и покажем её на главной, чтобы к ней было легко вернуться.',
          ),
          const SizedBox(height: 24),
          DecoratedBox(
            decoration: BoxDecoration(
              color: FieldColors.accentSurface,
              border: Border.all(color: FieldColors.accentLine),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tool.title,
                    style: FieldType.heading.copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 8),
                  _description(tool.detail),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _description('Рекомендацию можно изменить в настройках'),
        ];
    }
  }

  Widget _title(String text, {double size = 32}) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, style: FieldType.heading.copyWith(fontSize: size)),
    ),
  );

  Widget _description(String text) => Text(
    text,
    style: const TextStyle(fontSize: 16, height: 1.4, color: FieldColors.muted),
  );

  Widget _choice(String text, VoidCallback onTap, {String? illustration}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: FieldColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            side: BorderSide(color: FieldColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            onTap: _saving ? null : onTap,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            leading: illustration == null
                ? null
                : SizedBox(
                    width: 60,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: FocusArtwork(illustration),
                    ),
                  ),
            title: Text(text, style: const TextStyle(height: 1.3)),
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: FieldColors.muted,
              size: 20,
            ),
          ),
        ),
      );

  Widget _footer() {
    final welcome = _step == _Step.welcome;
    final result = _step == _Step.result;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_saveFailed)
            Semantics(
              liveRegion: true,
              child: const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Не удалось сохранить выбор. Попробуйте ещё раз.'),
              ),
            ),
          if (welcome || result)
            FilledButton(
              onPressed: _saving
                  ? null
                  : welcome
                  ? () => _goTo(_Step.area)
                  : () => _finish(_tool!.id),
              child: Text(
                welcome
                    ? 'Подобрать первый шаг'
                    : widget.firstLaunch
                    ? 'Перейти на главную'
                    : 'Сохранить рекомендацию',
                textAlign: TextAlign.center,
              ),
            ),
          if (widget.firstLaunch || (_step == _Step.area && widget.canClear))
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: _saving ? null : () => _finish(null),
              child: Text(
                widget.firstLaunch ? 'Пропустить' : 'Убрать рекомендацию',
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}
