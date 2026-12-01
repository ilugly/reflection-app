import 'package:material_ui/material_ui.dart';

import 'draft_store.dart';
import 'focus_scenario_pages.dart';
import 'focus_scenarios.dart';
import 'focus_topics.dart';
import 'help_layout.dart';
import 'practice_library.dart';
import 'practices.dart';
import 'theme.dart';

enum CatalogKind {
  all('Все'),
  cbt('КПТ'),
  situation('Ситуации'),
  favorites('Избранное');

  const CatalogKind(this.label);
  final String label;
}

class CatalogTool {
  const CatalogTool({
    required this.id,
    required this.title,
    required this.detail,
    required this.keywords,
    required this.kind,
    required this.page,
  });

  final String id;
  final String title;
  final String detail;
  final String keywords;
  final CatalogKind kind;
  final Widget Function() page;

  bool matches(String query) {
    String normalize(String value) => value.toLowerCase().replaceAll('ё', 'е');
    final content = normalize('$title $detail $keywords');
    return normalize(query.trim()).split(RegExp(r'\s+')).every(content.contains);
  }
}

const _pauseReflectionId = 'focus_pause:reflection';

String toolIdForFocusChoice(FocusChoice choice) {
  final scenario = choice.scenario;
  if (scenario == null) return 'practice:${choice.practiceId}';
  if (scenario == ScenarioId.pause && !choice.immediate) {
    return _pauseReflectionId;
  }
  return scenario.activityId;
}

List<CatalogTool> catalogTools(
  DraftStore store,
  OpenActivityPlan openActivityPlan,
) => [
  for (final practice in practices)
    CatalogTool(
      id: 'practice:${practice.id}',
      title: practice.title,
      detail: practice.description,
      keywords:
          '${practice.method} ${practice.concerns.map((item) => item.label).join(' ')}',
      kind: CatalogKind.cbt,
      page: () => PracticeDetail(store: store, practice: practice),
    ),
  for (final item in focusScenarios.entries)
    CatalogTool(
      id: item.key.activityId,
      title: item.value.title,
      detail: item.key == ScenarioId.pause
          ? 'Подобрать фразу для паузы'
          : item.value.stages.first.title,
      keywords:
          '${item.value.source} ${item.value.stages.map((stage) => stage.title).join(' ')}',
      kind: CatalogKind.situation,
      page: () => item.key == ScenarioId.pause
          ? FocusPausePage(store: store)
          : FocusScenarioPage(
              store: store,
              id: item.key,
              openActivityPlan: openActivityPlan,
            ),
    ),
  CatalogTool(
    id: _pauseReflectionId,
    title: 'Разобрать резкую реакцию',
    detail: 'Вспомнить, что задело, и подобрать ответ на будущее.',
    keywords: 'раздражение напряжение разговор',
    kind: CatalogKind.situation,
    page: () => FocusScenarioPage(
      store: store,
      id: ScenarioId.pause,
      openActivityPlan: openActivityPlan,
    ),
  ),
];

class ToolCatalogPage extends StatefulWidget {
  const ToolCatalogPage({
    super.key,
    required this.tools,
    required this.favorites,
    required this.onFavorite,
  });

  final List<CatalogTool> tools;
  final Set<String> favorites;
  final Future<void> Function(String, bool) onFavorite;

  @override
  State<ToolCatalogPage> createState() => _ToolCatalogPageState();
}

class _ToolCatalogPageState extends State<ToolCatalogPage> {
  late final _favorites = {...widget.favorites};
  CatalogKind _kind = CatalogKind.all;
  String _query = '';
  bool _busy = false;

  Future<void> _toggle(String id) async {
    if (_busy) return;
    final enabled = !_favorites.contains(id);
    setState(() => _busy = true);
    try {
      await widget.onFavorite(id, enabled);
      if (mounted) {
        setState(() {
          if (enabled) {
            _favorites.add(id);
          } else {
            _favorites.remove(id);
          }
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось сохранить избранное. Попробуйте ещё раз.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tools = widget.tools.where((tool) => tool.matches(_query) &&
        (_kind == CatalogKind.all ||
         (_kind == CatalogKind.favorites ? _favorites.contains(tool.id) : tool.kind == _kind)));
    return HelpPage(
      title: 'Каталог практик',
      children: [
        const HelpHeading('Найдите свой инструмент'),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            labelText: 'Поиск по практикам',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final kind in CatalogKind.values)
              ChoiceChip(
                label: Text(kind.label),
                selected: kind == _kind,
                onSelected: (_) => setState(() => _kind = kind),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (tools.isEmpty)
          Text(_kind == CatalogKind.favorites && _query.trim().isEmpty
              ? 'Сохраняйте подходящие практики в избранное, чтобы вернуться к ним позже.'
              : 'Ничего не найдено. Попробуйте другой запрос или фильтр.'),
        for (final tool in tools) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tool.title),
            subtitle: Text(tool.detail),
            onTap: () {
              FocusScope.of(context).unfocus();
              openHelpPage(context, tool.page());
            },
            trailing: IconButton(
              tooltip: _favorites.contains(tool.id) ? 'Убрать из избранного' : 'В избранное',
              onPressed: _busy ? null : () => _toggle(tool.id),
              icon: Icon(_favorites.contains(tool.id) ? Icons.bookmark : Icons.bookmark_border,
                color: _favorites.contains(tool.id) ? FieldColors.accent : FieldColors.muted),
            ),
          ),
          const Divider(),
        ],
      ],
    );
  }
}
