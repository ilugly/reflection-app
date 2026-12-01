import 'dart:async';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'copy.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'entry_page.dart';
import 'emotion_pages.dart';
import 'emotion_store.dart';
import 'focus_pages.dart';
import 'focus_scenario_pages.dart';
import 'focus_scenarios.dart';
import 'focus_topics.dart';
import 'help_layout.dart';
import 'history.dart';
import 'practice_calendar_page.dart';
import 'practice_library.dart';
import 'practice_plan.dart';
import 'practice_plan_pages.dart';
import 'practice_plan_store.dart';
import 'practice_reminders.dart';
import 'practices.dart';
import 'screening_pages.dart';
import 'self_care_pages.dart';
import 'self_care_store.dart';
import 'situation.dart';
import 'support.dart';
import 'theme.dart';

enum _HomeTab { now, practices, screening, personal }

class QuietFieldHome extends StatefulWidget {
  const QuietFieldHome({
    super.key,
    required this.store,
    required this.planStore,
    this.emotionStore = const SecureEmotionStore(),
    this.careStore = const SecureCareStore(),
  });

  final DraftStore store;
  final PracticePlanStore planStore;
  final EmotionStore emotionStore;
  final CareStore careStore;

  @override
  State<QuietFieldHome> createState() => _QuietFieldHomeState();
}

class _QuietFieldHomeState extends State<QuietFieldHome> {
  _HomeTab _tab = _HomeTab.now;
  bool _showSituations = false;
  Draft? _draft;
  Draft? _pendingResult;
  bool _pauseReady = false;
  bool _activityPlanOpen = false;
  bool _loading = true;
  bool _readFailed = false;
  bool _routeOpen = false;
  PracticeProgram? _program;
  static const _reminders = PracticeReminders();
  bool _planReadFailed = false;
  bool _marking = false;
  final _calendarDate = ValueNotifier(planDate(DateTime.now()));
  Timer? _midnight;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
    unawaited(_readProgram());
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _watchMidnight();
        if (!_routeOpen && !_marking) unawaited(_readProgram());
        if (!_routeOpen && !_loading) unawaited(_read());
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _midnight?.cancel();
    _calendarDate.dispose();
    super.dispose();
  }

  void _watchMidnight() {
    _midnight?.cancel();
    if (_program?.active == null) return;
    final now = DateTime.now();
    final date = planDate(now);
    if (_calendarDate.value != date) {
      _calendarDate.value = date;
      setState(() {});
    }
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(nextDay.difference(now), _watchMidnight);
  }

  Future<void> _readProgram() async {
    try {
      final program = await widget.planStore.read();
      if (mounted) {
        setState(() {
          _program = program;
          _planReadFailed = false;
        });
        _watchMidnight();
      }
      await _syncReminder(program);
    } catch (_) {
      if (mounted) setState(() => _planReadFailed = true);
    }
  }

  Future<PracticeProgram> _updateProgram(
    PracticeProgram Function(PracticeProgram) change,
  ) async {
    final program = await widget.planStore.update(change);
    if (mounted) {
      setState(() => _program = program);
      _watchMidnight();
    }
    await _syncReminder(program);
    return program;
  }

  Future<void> _syncReminder(PracticeProgram program) async {
    try {
      await _reminders.sync(program.calendar.reminder, DateTime.now());
    } on MissingPluginException {
      // Native reminders are available on Android and iOS.
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Не удалось обновить напоминание. Откройте календарь и попробуйте ещё раз.',
            ),
          ),
        );
      }
    }
  }

  void _openCalendar({DateTime? date}) {
    final program = _program;
    if (program?.active == null) return;
    unawaited(
      _open(
        PracticeCalendarPage(
          initial: program!,
          onUpdate: _updateProgram,
          reminders: _reminders,
          calendarDate: _calendarDate,
          initialDate: date,
        ),
      ),
    );
  }

  void _setupPlan() {
    final active = _program?.active;
    unawaited(
      _open(
        PracticePlanSetup(
          onSkip: active == null
              ? () => _updateProgram((program) => program.dismiss())
              : null,
          onSave: (topic, goal, step, shortStep, schedule, tried) =>
              _updateProgram(
                (program) => _applyPlan(
                  program,
                  topic,
                  goal,
                  step,
                  shortStep,
                  schedule,
                  tried,
                ),
              ),
        ),
      ),
    );
  }

  bool _isSamePlan(
    PracticePlan? plan,
    PlanTopic topic,
    String goal,
    String step,
  ) =>
      plan != null &&
      plan.topic == topic &&
      plan.goal == goal &&
      plan.step == step;

  PracticeProgram _applyPlan(
    PracticeProgram program,
    PlanTopic topic,
    String goal,
    String step,
    String shortStep,
    PracticeSchedule schedule,
    bool tried,
  ) {
    final today = DateTime.now();
    final current = program.active;
    final plan = current != null && _isSamePlan(current, topic, goal, step)
        ? current.reschedule(schedule, today)
        : PracticePlan(
            id: (current?.id ?? 0) + 1,
            topic: topic,
            goal: goal,
            step: step,
            shortStep: shortStep,
            startsOn: planDate(today),
            schedule: schedule,
          );
    final updated = program.withPlan(plan);
    return tried ? updated.complete(plan.id, today, firstTry: true) : updated;
  }

  Future<void> _planActivity(BuildContext source, String activity) async {
    if (_activityPlanOpen) return;
    _activityPlanOpen = true;
    try {
      final current = (await widget.planStore.read()).active;
      if (!mounted || !source.mounted) return;
      const goal = 'Повторить занятие';
      if (current != null &&
          !_isSamePlan(current, PlanTopic.mood, goal, activity)) {
        final confirmed = await showDialog<bool>(
          context: source,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: const Text('Заменить текущий план?'),
            content: const Text(
              'При сохранении нового занятия расписание, переносы, паузы и напоминание прежнего плана сбросятся.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Оставить текущий'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Настроить новый'),
              ),
            ],
          ),
        );
        if (confirmed != true || !source.mounted || !mounted) return;
      }
      var saved = false;
      await Navigator.of(source).push<void>(
        MaterialPageRoute(
          builder: (_) => PracticeSchedulePage(
            planStep: activity,
            onSave: (schedule) async {
              await _updateProgram((program) {
                if (program.active?.id != current?.id) {
                  // A failed platform response can arrive after the write.
                  if (program.active?.id == (current?.id ?? 0) + 1 &&
                      _isSamePlan(
                        program.active,
                        PlanTopic.mood,
                        goal,
                        activity,
                      )) {
                    return program;
                  }
                  throw StateError('The active plan changed.');
                }
                return _applyPlan(
                  program,
                  PlanTopic.mood,
                  goal,
                  activity,
                  'Подготовиться к занятию или уделить ему одну минуту.',
                  schedule,
                  false,
                );
              });
              saved = true;
            },
          ),
        ),
      );
      if (saved && source.mounted) {
        ScaffoldMessenger.of(source).showSnackBar(
          const SnackBar(content: Text('Занятие сохранено в личном плане.')),
        );
      }
    } catch (_) {
      if (source.mounted) {
        ScaffoldMessenger.of(source).showSnackBar(
          const SnackBar(
            content: Text(
              'Не удалось открыть личный план. Попробуйте ещё раз.',
            ),
          ),
        );
      }
    } finally {
      _activityPlanOpen = false;
    }
  }

  void _editSchedule(PracticePlan plan) {
    unawaited(
      _open(
        PracticeSchedulePage(
          initial: plan.schedule,
          onSave: (schedule) => _updateProgram((program) {
            final current = program.active;
            if (current == null || current.id != plan.id) return program;
            return program.withPlan(
              current.reschedule(schedule, DateTime.now()),
            );
          }),
        ),
      ),
    );
  }

  String _scheduleSummary(PracticeSchedule schedule) {
    final weekdays = schedule.weekdays.toList()..sort();
    final names = DateFormat.E('ru').dateSymbols.SHORTWEEKDAYS;
    return [
      schedule.rhythm.label,
      if (weekdays.isNotEmpty)
        weekdays.map((day) => names[day % DateTime.daysPerWeek]).join(', '),
      if (schedule.moment.isNotEmpty) schedule.moment,
    ].join(' · ');
  }

  Future<void> _markToday(PracticePlan plan, DateTime today) async {
    if (_marking) return;
    setState(() => _marking = true);
    try {
      await _updateProgram((program) => program.complete(plan.id, today));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось сохранить отметку. Попробуйте ещё раз.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  Future<void> _read() async {
    setState(() {
      _loading = true;
      _readFailed = false;
    });
    try {
      final entries = await widget.store.list();
      if (mounted) {
        setState(() {
          _draft = entries.where((entry) => !entry.completed).firstOrNull;
          _pendingResult = entries.where(awaitsScenarioResult).firstOrNull;
          _pauseReady = entries.any(
            (entry) =>
                scenarioIdOf(entry) == ScenarioId.pause &&
                entry.completed &&
                [
                  'phrase',
                  'own_phrase',
                  'moment',
                  'signal',
                ].any((key) => entry.answer(key).isNotEmpty),
          );
        });
      }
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
          .push<Object?>(MaterialPageRoute(builder: (_) => page));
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
      final today = DateTime.now();
      final plan = _planReadFailed ? null : _program?.active;
      final completed = plan != null && _program!.completed(plan, today);
      final showToday = plan != null && _program!.canStartOn(today);
      const padding = EdgeInsets.fromLTRB(24, 20, 24, 8);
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
                  if (showToday) ...[
                    _todayCard(plan, today, completed),
                    const SizedBox(height: 6),
                  ] else
                    const HelpHeading(HomeCopy.question),
                  if (_pendingResult case final pending?
                      when !_loading && !_readFailed) ...[
                    HelpLink(
                      'Добавить итог',
                      pending.situation,
                      () => _open(
                        FocusScenarioPage(
                          store: widget.store,
                          id: scenarioIdOf(pending)!,
                          entry: pending,
                          startWithResult: true,
                        ),
                      ),
                      accented: true,
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (!showToday && !_showSituations) ...[
                    FocusTopicGrid(
                      topics: focusTopics.take(4),
                      maxArtHeight: bounds.maxHeight < 620 ? 64 : 128,
                      onSelect: (topic) => _open(
                        FocusDetail(
                          store: widget.store,
                          topic: topic,
                          openActivityPlan: _planActivity,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (!showToday) _focusChoices(),
                  const SizedBox(height: 16),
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
                        if (_loading)
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('Открываем черновик…'),
                          )
                        else if (_readFailed)
                          HelpLink(
                            HomeCopy.readError,
                            EditorCopy.retry,
                            _read,
                            inset: 16,
                          )
                        else
                          HelpLink(
                            _draft == null
                                ? HomeCopy.write
                                : _draft!.activityId == null
                                ? HomeCopy.resume
                                : 'Продолжить практику',
                            null,
                            () => _open(
                              entryPage(widget.store, _draft, EditorCopy.back),
                            ),
                            inset: 16,
                            accented: true,
                          ),
                        if (_pauseReady && !_loading && !_readFailed)
                          _pauseLink(),
                        Semantics(
                          expanded: _showSituations,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            title: const Text(
                              'Разобрать ситуацию',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            trailing: Icon(
                              _showSituations
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              color: FieldColors.accent,
                            ),
                            onTap: () => setState(
                              () => _showSituations = !_showSituations,
                            ),
                          ),
                        ),
                        if (_showSituations)
                          Column(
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
                                ),
                              if (!_pauseReady) _pauseLink(showDivider: false),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (showToday) _focusChoices(),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => _open(const SupportPage()),
                      child: const Text('Нужна помощь'),
                    ),
                  ),
                  HelpLink(
                    emotionAddLabel,
                    null,
                    () => _open(EmotionEditor(store: widget.emotionStore)),
                  ),
                  HelpLink(
                    careAddLabel,
                    null,
                    () => _open(CareEditor(store: widget.careStore)),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _pauseLink({bool showDivider = true}) => HelpLink(
    'Раздражён сейчас',
    'Открыть фразу для паузы',
    () => _open(FocusPausePage(store: widget.store)),
    inset: 16,
    accented: true,
    showDivider: showDivider,
  );

  Widget _focusChoices() => LayoutBuilder(
    builder: (context, bounds) {
      final more = OutlinedButton.icon(
        onPressed: () => _open(
          FocusCatalog(store: widget.store, openActivityPlan: _planActivity),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        ),
        icon: const Icon(Icons.apps_rounded),
        label: const Text('Ещё темы'),
      );
      final survey = FilledButton.icon(
        onPressed: () => _open(
          FocusSurvey(store: widget.store, openActivityPlan: _planActivity),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: FieldColors.accentSurface,
          foregroundColor: FieldColors.accent,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          side: const BorderSide(color: FieldColors.accentLine),
        ),
        icon: const Icon(Icons.alt_route_rounded),
        label: const Text('Пройти опрос'),
      );
      final sideBySide =
          bounds.maxWidth >= 18 * MediaQuery.textScalerOf(context).scale(16);
      return sideBySide
          ? Row(
              spacing: 8,
              children: [
                Expanded(child: more),
                Expanded(child: survey),
              ],
            )
          : Column(
              spacing: 8,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [more, survey],
            );
    },
  );

  Widget _todayCard(PracticePlan plan, DateTime today, bool completed) {
    final moment = plan.scheduleOn(today)?.moment ?? '';
    return Card(
      margin: EdgeInsets.zero,
      color: FieldColors.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text('Сегодня', style: FieldType.heading),
            ),
            if (moment.isNotEmpty) Text(moment),
            Text(plan.step),
            if (completed)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Шаг выполнен'),
              )
            else
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: _marking
                        ? null
                        : () => _open(
                            PracticePlanAttempt(
                              step: plan.step,
                              shortStep: plan.shortStep,
                              onComplete: () => _updateProgram(
                                (program) => program.complete(plan.id, today),
                              ),
                            ),
                          ),
                    child: const Text('Начать'),
                  ),
                  TextButton(
                    onPressed: _marking ? null : () => _markToday(plan, today),
                    child: const Text('Уже сделал'),
                  ),
                  if (_program!.day(today, today).planned)
                    TextButton(
                      onPressed: _marking
                          ? null
                          : () => _openCalendar(date: today),
                      child: const Text('Перенести'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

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
    HelpLink(
      'Практики по темам',
      'Выбрать сценарий для своей ситуации',
      () => _open(
        FocusCatalog(store: widget.store, openActivityPlan: _planActivity),
      ),
      showDivider: false,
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
        () => _open(
          entryPage(
            widget.store,
            _draft,
            'В раздел «Моё»',
            openActivityPlan: _planActivity,
          ),
        ),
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
      () => _open(
        EntryHistory(store: widget.store, openActivityPlan: _planActivity),
      ),
      showDivider: false,
    ),
    const SizedBox(height: 20),
    HelpLink(
      emotionHistoryTitle,
      null,
      () => _open(emotionHistory(widget.emotionStore)),
    ),
    HelpLink(
      careHistoryTitle,
      null,
      () => _open(careHistory(widget.careStore)),
    ),
    HelpLink(
      careGoalTitle,
      null,
      () => _open(CareSettings(store: widget.careStore)),
    ),
    const SizedBox(height: 16),
    const HelpHeading('Личный план'),
    if (_planReadFailed) ...[
      const Text('Не удалось открыть личный план.'),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _readProgram,
          child: const Text('Повторить'),
        ),
      ),
    ] else if (_program case final program?) ...[
      if (program.active case final plan?) ...[
        Text(plan.topic.label),
        Text(plan.goal, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(plan.step),
        if (program.completed(plan, DateTime.now()))
          const Text('Сегодня шаг выполнен'),
        HelpLink(
          'Календарь практики',
          program.calendar.isPaused
              ? 'План на паузе'
              : 'Отметки, перенос и напоминание',
          _openCalendar,
        ),
        HelpLink(
          'Изменить расписание',
          _scheduleSummary(plan.schedule),
          () => _editSchedule(plan),
        ),
        HelpLink(
          'Изменить тему или цель',
          null,
          _setupPlan,
          showDivider: false,
        ),
      ] else
        HelpLink('Настроить личный план', null, _setupPlan, showDivider: false),
    ],
  ];
}

class _HomeNavigation extends StatelessWidget {
  const _HomeNavigation({required this.selected, required this.onSelected});

  final _HomeTab selected;
  final ValueChanged<_HomeTab> onSelected;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home_rounded),
      label: 'Сейчас',
    ),
    NavigationDestination(
      icon: Icon(Icons.self_improvement_rounded),
      label: 'Практики',
    ),
    NavigationDestination(
      icon: Icon(Icons.assignment_outlined),
      selectedIcon: Icon(Icons.assignment_rounded),
      label: 'Тесты',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline_rounded),
      selectedIcon: Icon(Icons.person_rounded),
      label: 'Моё',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final lowerOnIPhone =
        theme.platform == TargetPlatform.iOS &&
        MediaQuery.orientationOf(context) == Orientation.portrait;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomGap =
        (bottomInset - (lowerOnIPhone ? 10 : 0)).clamp(10.0, double.infinity) +
        4;
    return MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.fromLTRB(20, 6, 20, bottomGap),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Material(
              color: const Color(0xff252527),
              elevation: 3,
              shadowColor: const Color(0x55000000),
              shape: const StadiumBorder(
                side: BorderSide(color: Color(0xff3d3d40)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedAlign(
                          alignment: AlignmentDirectional(
                            2 * selected.index / (_destinations.length - 1) - 1,
                            0,
                          ),
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          child: FractionallySizedBox(
                            widthFactor: 1 / _destinations.length,
                            heightFactor: 1,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 2),
                              child: DecoratedBox(
                                key: ValueKey('home-navigation-indicator'),
                                decoration: ShapeDecoration(
                                  color: Color(0xff3f3f42),
                                  shape: StadiumBorder(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Theme(
                      data: theme.copyWith(
                        splashFactory: NoSplash.splashFactory,
                        navigationBarTheme: NavigationBarThemeData(
                          iconTheme: WidgetStateProperty.resolveWith(
                            (states) => IconThemeData(
                              size: 26,
                              color: states.contains(WidgetState.selected)
                                  ? FieldColors.accent
                                  : FieldColors.muted,
                            ),
                          ),
                        ),
                      ),
                      child: NavigationBar(
                        height: 52,
                        elevation: 0,
                        backgroundColor: Colors.transparent,
                        indicatorColor: Colors.transparent,
                        labelBehavior:
                            NavigationDestinationLabelBehavior.alwaysHide,
                        animationDuration: duration,
                        selectedIndex: selected.index,
                        onDestinationSelected: (index) =>
                            onSelected(_HomeTab.values[index]),
                        destinations: _destinations,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
