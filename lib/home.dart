import 'dart:async';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'copy.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'entry_page.dart';
import 'help_layout.dart';
import 'history.dart';
import 'point_field.dart';
import 'practice_library.dart';
import 'practices.dart';
import 'screening_pages.dart';
import 'situation.dart';
import 'support.dart';
import 'theme.dart';

enum _HomeTab { now, practices, screening, personal }

class QuietFieldHome extends StatefulWidget {
  const QuietFieldHome({super.key, required this.name, required this.store});

  final String name;
  final DraftStore store;

  @override
  State<QuietFieldHome> createState() => _QuietFieldHomeState();
}

class _QuietFieldHomeState extends State<QuietFieldHome> {
  _HomeTab _tab = _HomeTab.now;
  Draft? _draft;
  bool _loading = true;
  bool _readFailed = false;
  bool _routeOpen = false;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    setState(() {
      _loading = true;
      _readFailed = false;
    });
    try {
      final draft = await widget.store.read();
      if (mounted) setState(() => _draft = draft);
    } catch (_) {
      if (mounted) setState(() => _readFailed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Widget page) async {
    if (_routeOpen) return;
    _routeOpen = true;
    try {
      await Navigator.of(context)
          .push<void>(MaterialPageRoute(builder: (_) => page));
      if (mounted && !_loading) await _read();
    } finally {
      _routeOpen = false;
    }
  }

  void _select(_HomeTab tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: _tab == _HomeTab.now,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _tab != _HomeTab.now) _select(_HomeTab.now);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: FieldColors.background,
        ),
        child: Scaffold(
          bottomNavigationBar: _HomeNavigation(
            selected: _tab,
            onSelected: _select,
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: switch (_tab) {
                  _HomeTab.now => _now(),
                  _HomeTab.screening => ScreeningList(
                    key: const PageStorageKey(_HomeTab.screening),
                    store: widget.store,
                    onOpen: _open,
                  ),
                  _HomeTab.practices || _HomeTab.personal => ListView(
                    key: PageStorageKey(_tab),
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    children: _tab == _HomeTab.practices
                        ? _practices()
                        : _personal(),
                  ),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _now() => LayoutBuilder(
    builder: (context, bounds) {
      const padding = EdgeInsets.fromLTRB(24, 20, 24, 8);
      final textScale = (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(
        1.0,
        2.0,
      );
      final fieldHeight =
          (bounds.maxHeight - 452).clamp(80.0, 224.0) / textScale;
      final displaySize = (bounds.maxWidth * .115).clamp(38.0, 52.0);
      final questionSize = displaySize + (22 - displaySize) * (textScale - 1);
      return SingleChildScrollView(
        key: const PageStorageKey(_HomeTab.now),
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (bounds.maxHeight - padding.vertical).clamp(
              0.0,
              double.infinity,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _NowHeader(name: widget.name),
                  const SizedBox(height: 12),
                  ExcludeSemantics(
                    child: RepaintBoundary(
                      child: SizedBox(
                        height: fieldHeight,
                        child: const CustomPaint(painter: PointField()),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    header: true,
                    child: Text(
                      HomeCopy.question,
                      style: FieldType.heading.copyWith(
                        fontSize: questionSize,
                        height: 1.02,
                        letterSpacing: -1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    color: FieldColors.accentSurface,
                    clipBehavior: Clip.antiAlias,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                      side: BorderSide(color: FieldColors.accentLine),
                    ),
                    child: Column(
                      children: [
                        for (final situation in Situation.values)
                          HelpLink(
                            situation.title,
                            null,
                            () => _open(
                              SituationPage(
                                store: widget.store,
                                situation: situation,
                              ),
                            ),
                            inset: 16,
                            accented: true,
                            showDivider: situation != Situation.values.last,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => _open(const SupportPage()),
                      child: const Text('Нужна помощь'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  List<Widget> _practices() => [
    const HelpHeading('Практики КПТ'),
    for (final concern in Concern.values)
      HelpLink(
        concern.label,
        practices
            .firstWhere((practice) => practice.concerns.contains(concern))
            .method,
        () => _open(PracticeLibrary(store: widget.store, concern: concern)),
      ),
  ];

  List<Widget> _personal() => [
    const HelpHeading('Дневник и история'),
    if (_readFailed) ...[
      const Text(HomeCopy.readError),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _read,
          child: const Text(EditorCopy.retry),
        ),
      ),
    ] else if (_loading)
      const Text('Открываем черновик…')
    else if (_draft != null)
      HelpLink(
        _draft!.activityId == null ? HomeCopy.resume : 'Продолжить практику',
        _draft!.activityId == null ? 'Незавершённая запись' : _draft!.situation,
        () => _open(entryPage(widget.store, _draft, 'В раздел «Моё»')),
      ),
    const SizedBox(height: 16),
    FilledButton(
      onPressed: () => _open(entryPage(widget.store, null, 'В раздел «Моё»')),
      child: const Text(HomeCopy.write),
    ),
    const SizedBox(height: 16),
    HelpLink(
      HomeCopy.entries,
      'Записи, практики и сохранённые баллы',
      () => _open(EntryHistory(store: widget.store)),
      showDivider: false,
    ),
  ];
}

class _HomeNavigation extends StatelessWidget {
  const _HomeNavigation({required this.selected, required this.onSelected});

  final _HomeTab selected;
  final ValueChanged<_HomeTab> onSelected;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(16, 4, 16, 8),
    child: Align(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Material(
          color: FieldColors.surface,
          shape: const StadiumBorder(side: BorderSide(color: FieldColors.line)),
          clipBehavior: Clip.antiAlias,
          child: NavigationBar(
            height: 56,
            elevation: 0,
            backgroundColor: Colors.transparent,
            indicatorColor: FieldColors.accentSurface,
            labelPadding: EdgeInsets.zero,
            animationDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: states.contains(WidgetState.selected)
                    ? FieldColors.accent
                    : FieldColors.muted,
              ),
            ),
            selectedIndex: selected.index,
            onDestinationSelected: (index) =>
                onSelected(_HomeTab.values[index]),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.today_outlined, size: 22),
                selectedIcon: Icon(
                  Icons.today,
                  size: 22,
                  color: FieldColors.accent,
                ),
                label: 'Сейчас',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined, size: 22),
                selectedIcon: Icon(
                  Icons.grid_view,
                  size: 22,
                  color: FieldColors.accent,
                ),
                label: 'Практики',
              ),
              NavigationDestination(
                icon: Icon(Icons.assignment_outlined, size: 22),
                selectedIcon: Icon(
                  Icons.assignment,
                  size: 22,
                  color: FieldColors.accent,
                ),
                label: 'Тесты',
              ),
              NavigationDestination(
                icon: Icon(Icons.bookmark_border, size: 22),
                selectedIcon: Icon(
                  Icons.bookmark,
                  size: 22,
                  color: FieldColors.accent,
                ),
                label: 'Моё',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _NowHeader extends StatelessWidget {
  const _NowHeader({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 16,
    runSpacing: 4,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              color: FieldColors.accent,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(dimension: 8),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      Text(
        DateFormat.MMMMd('ru').format(DateTime.now()),
        style: const TextStyle(fontSize: 14, color: FieldColors.muted),
      ),
    ],
  );
}
