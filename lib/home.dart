import 'dart:async';

import 'package:flutter/services.dart';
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

enum _HomeTab { now, practices, personal }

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
          bottomNavigationBar: NavigationBar(
            backgroundColor: FieldColors.background,
            indicatorColor: FieldColors.button,
            selectedIndex: _tab.index,
            onDestinationSelected: (index) => _select(_HomeTab.values[index]),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.today_outlined),
                label: 'Сейчас',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                label: 'Практики',
              ),
              NavigationDestination(
                icon: Icon(Icons.bookmark_border),
                label: 'Моё',
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  key: PageStorageKey(_tab),
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
                  children: switch (_tab) {
                    _HomeTab.now => _now(),
                    _HomeTab.practices => _practices(),
                    _HomeTab.personal => _personal(),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _now() => [
    Text(
      widget.name,
      style: const TextStyle(
        color: FieldColors.muted,
        fontWeight: FontWeight.w600,
      ),
    ),
    const ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(height: 64, child: CustomPaint(painter: PointField())),
      ),
    ),
    const HelpHeading(HomeCopy.question),
    for (final situation in Situation.values)
      HelpLink(
        situation.title,
        situation.description,
        () => _open(SituationPage(store: widget.store, situation: situation)),
      ),
    const SizedBox(height: 8),
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: () => _open(const SupportPage()),
        child: const Text('Нужна помощь'),
      ),
    ),
  ];

  List<Widget> _practices() => [
    const HelpHeading('Выберите по ситуации'),
    for (final concern in Concern.values)
      HelpLink(
        concern.label,
        practices
            .firstWhere((practice) => practice.concerns.contains(concern))
            .method,
        () => _open(PracticeLibrary(store: widget.store, concern: concern)),
      ),
    HelpLink(
      'Проверить самочувствие',
      'Короткие опросники о тревоге и настроении.',
      () => _open(ScreeningList(store: widget.store)),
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
    HelpLink(
      HomeCopy.write,
      'Новая запись в дневнике',
      () => _open(entryPage(widget.store, null, 'В раздел «Моё»')),
    ),
    HelpLink(
      HomeCopy.entries,
      'Записи, практики и сохранённые баллы',
      () => _open(EntryHistory(store: widget.store)),
    ),
  ];
}
