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
import 'help_layout.dart';
import 'history.dart';
import 'home_preferences.dart';
import 'personalization_page.dart';
import 'journal_history.dart';
import 'moment_help_page.dart';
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
import 'theme.dart';
import 'today_page.dart';
import 'tool_catalog.dart';
import 'support.dart';
import 'weekly_journal_count.dart';

enum _HomeTab { today, practices, journal, progress }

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
  _HomeTab _tab = _HomeTab.today;
  Draft? _draft;
  Draft? _pendingResult;
  bool _activityPlanOpen = false;
  bool _loading = true;
  bool _readFailed = false;
  bool _routeOpen = false;
  PracticeProgram? _program;
  Future<JournalSnapshot>? _progressEntries;
  late final _history = JournalHistory(
    drafts: widget.store,
    emotions: widget.emotionStore,
    care: widget.careStore,
  );
  static const _reminders = PracticeReminders();
  bool _planReadFailed = false;
  static const _preferencesStore = HomePreferencesStore();
  HomePreferences _preferences = HomePreferences();
  bool _preferencesAvailable = false;
  bool _preferencesFailed = false;
  bool _marking = false;
  final _calendarDate = ValueNotifier(planDate(DateTime.now()));
  Timer? _midnight;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
    unawaited(_readProgram());
    unawaited(_readPreferences());
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _watchMidnight();
        if (!_routeOpen && !_marking) unawaited(_readProgram());
        if (!_routeOpen && !_loading) unawaited(_read());
        if (!_routeOpen && _tab == _HomeTab.progress) _readProgress();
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
      if (mounted && _tab == _HomeTab.progress) _readProgress();
      if (mounted && !_loading) await _read();
    } finally {
      _routeOpen = false;
    }
  }

  Future<void> _readPreferences() async {
    try {
      final preferences = await _preferencesStore.read();
      if (mounted) {
        setState(() {
          _preferences = preferences;
          _preferencesAvailable = true;
          _preferencesFailed = false;
        });
      }
    } on MissingPluginException {
      // Widget tests and platforms without the native channel use defaults.
    } catch (_) {
      if (mounted) setState(() => _preferencesFailed = true);
    }
  }

  Future<void> _savePreferences(HomePreferences layout) async {
    await _preferencesStore.saveLayout(layout);
    if (mounted) {
      setState(() {
        _preferences = layout.copyWith(
          configured: true,
          favorites: _preferences.favorites,
        );
      });
    }
  }

  void _personalize() {
    unawaited(_open(PersonalizationPage(
      initial: _preferences,
      onSave: _savePreferences,
    )));
  }

  Future<void> _dismissIntroduction() async {
    try {
      await _savePreferences(_preferences);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось сохранить настройки.')),
        );
      }
    }
  }

  Widget _catalog() => ToolCatalogPage(
    tools: catalogTools(widget.store, _planActivity),
    favorites: _preferences.favorites,
    onFavorite: (id, enabled) async {
      await _preferencesStore.setFavorite(id, enabled);
      if (mounted) {
        setState(() {
          _preferences = _preferences.copyWith(
            favorites: enabled
                ? {..._preferences.favorites, id}
                : _preferences.favorites.where((item) => item != id),
          );
        });
      }
    },
  );

  Widget _settings() => HelpPage(
    title: settingsTitle,
    children: [
      HelpLink('Интересы и главный экран', 'Выберите нужные инструменты',
        () {
          openHelpPage(context, PersonalizationPage(
            initial: _preferences,
            onSave: _savePreferences,
          ));
        },
      ),
      if (_preferencesFailed)
        HelpLink('Не удалось прочитать настройки', EditorCopy.retry,
          () => unawaited(_readPreferences())),
      HelpLink(careGoalTitle, 'Забота о себе',
        () => openHelpPage(context, CareSettings(store: widget.careStore))),
      if (_program?.active != null)
        HelpLink('Напоминание личного плана', 'Управляется в календаре',
        () {
          if (_program?.active != null) {
            final program = _program!;
            openHelpPage(context, PracticeCalendarPage(
              initial: program,
              onUpdate: _updateProgram,
              reminders: _reminders,
              calendarDate: _calendarDate,
            ));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Сначала создайте личный план в разделе «Прогресс».')),
            );
          }
        }),
      const SizedBox(height: 16),
      const Text('Конфиденциальность', style: TextStyle(fontSize: 20)),
      const SizedBox(height: 8),
      const Text('Записи и настройки хранятся на устройстве. Регистрация и интернет не нужны. При удалении приложения или потере устройства записи могут быть утрачены: резервного копирования пока нет.'),
      const SizedBox(height: 16),
      const Text('О приложении', style: TextStyle(fontSize: 20)),
      const Text('Поле зрения — инструменты рефлексии и самопомощи для взрослых. Не заменяет профессиональную помощь.'),
      const SupportLink(),
    ],
  );

  void _readProgress() {
    final entries = _history.read();
    setState(() {
      _progressEntries = entries;
    });
  }

  void _select(_HomeTab tab) {
    if (_tab == tab) return;
    if (tab == _HomeTab.progress) _readProgress();
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: _tab == _HomeTab.today,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _tab != _HomeTab.today) _select(_HomeTab.today);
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
                  _HomeTab.today => _today(),
                  _HomeTab.practices ||
                  _HomeTab.journal ||
                  _HomeTab.progress => ListView(
                    key: PageStorageKey(_tab),
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    children: switch (_tab) {
                      _HomeTab.practices => _practices(),
                      _HomeTab.journal => _journal(),
                      _ => _progress(),
                    },
                  ),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _today() {
    final pending = _readFailed ? null : _pendingResult;
    return TodayPage(
      key: const PageStorageKey(_HomeTab.today),
      onEmotion: () => _open(EmotionEditor(store: widget.emotionStore)),
      onCare: () => _open(CareEditor(store: widget.careStore)),
      onHelp: () => _open(
        MomentHelpPage(store: widget.store, openActivityPlan: _planActivity),
      ),
      onWrite: () => _open(entryPage(widget.store, null, EditorCopy.back)),
      onSettings: () => _open(_settings()),
      onCatalog: () => _open(_catalog()),
      modules: _preferences.visible,
      introduction: _preferencesAvailable && !_preferences.configured
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HelpLink('Настроить под себя', 'Выберите интересы и блоки главной', _personalize),
                TextButton(onPressed: _dismissIntroduction, child: const Text('Не сейчас')),
              ],
            )
          : null,
      writeLabel: HomeCopy.write,
      plan: _todayPlan(),
      followUp: pending == null
          ? _draftLink(exitLabel: EditorCopy.back)
          : HelpLink(
              'Добавить итог',
              pending.situation,
              () => _open(
                FocusScenarioPage(
                  store: widget.store,
                  id: scenarioIdOf(pending)!,
                  entry: pending,
                  startWithResult: true,
                  openActivityPlan: _planActivity,
                ),
              ),
              accented: true,
            ),
    );
  }

  Widget? _todayPlan() {
    if (_planReadFailed) {
      return HelpLink(
        'Не удалось открыть личный план.',
        EditorCopy.retry,
        _readProgram,
      );
    }
    final program = _program;
    if (program == null) return null;
    final plan = program.active;
    if (plan == null) {
      return program.dismissed
          ? null
          : HelpLink(
              'Настроить личный план',
              null,
              _setupPlan,
              showDivider: false,
            );
    }
    final today = DateTime.now();
    final completed = program.completed(plan, today);
    final canStart = program.canStartOn(today) && !completed && !_marking;
    return TodayPlanCard(
      step: plan.step,
      moment: plan.scheduleOn(today)?.moment ?? '',
      completed: completed,
      paused: program.calendar.isPaused,
      onCalendar: _openCalendar,
      onStart: canStart
          ? () => _open(
              PracticePlanAttempt(
                step: plan.step,
                shortStep: plan.shortStep,
                onComplete: () => _updateProgram(
                  (program) => program.complete(plan.id, today),
                ),
              ),
            )
          : null,
      onMark: canStart ? () => _markToday(plan, today) : null,
      onMove: canStart && program.day(today, today).planned
          ? () => _openCalendar(date: today)
          : null,
    );
  }

  Widget? _draftLink({required String exitLabel}) {
    if (_readFailed) {
      return HelpLink(HomeCopy.readError, EditorCopy.retry, _read);
    }
    final draft = _loading ? null : _draft;
    if (draft == null) return null;
    return HelpLink(
      draft.activityId == null ? HomeCopy.resume : 'Продолжить практику',
      draft.activityId == null ? 'Незавершённая запись' : draft.situation,
      () => _open(
        entryPage(
          widget.store,
          draft,
          exitLabel,
          openActivityPlan: _planActivity,
        ),
      ),
      showDivider: false,
    );
  }

  List<Widget> _practices() => [
    const HelpHeading('Практики КПТ'),
    HelpLink('Каталог и избранное', 'Поиск по упражнениям и сценариям',
      () => _open(_catalog())),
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
    HelpLink(momentHelpTitle, 'Подобрать действие по ситуации',
      () => _open(MomentHelpPage(store: widget.store, openActivityPlan: _planActivity))),
  ];

  List<Widget> _journal() => [
    const HelpHeading('Дневник'),
    ?_draftLink(exitLabel: 'В раздел «Дневник»'),
    const SizedBox(height: 16),
    FilledButton(
      onPressed: () =>
          _open(entryPage(widget.store, null, 'В раздел «Дневник»')),
      child: const Text(HomeCopy.write),
    ),
    const SizedBox(height: 16),
    HelpLink(
      HomeCopy.entries,
      'Мысли, эмоции, забота, практики и баллы',
      () => _open(
        EntryHistory(
          store: widget.store,
          emotionStore: widget.emotionStore,
          careStore: widget.careStore,
          openActivityPlan: _planActivity,
        ),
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
  ];

  List<Widget> _progress() => [
    const HelpHeading('Прогресс'),
    WeeklyJournalCount(snapshot: _progressEntries, onRetry: _readProgress),
    const SizedBox(height: 8),
    HelpLink(
      'Опросники',
      null,
      () => _open(
        Scaffold(
          appBar: AppBar(),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ScreeningList(
                  store: widget.store,
                  onOpen: (page) => openHelpPage(context, page),
                ),
              ),
            ),
          ),
        ),
      ),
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
      label: 'Сегодня',
    ),
    NavigationDestination(
      icon: Icon(Icons.self_improvement_rounded),
      label: 'Практики',
    ),
    NavigationDestination(
      icon: Icon(Icons.book_outlined),
      selectedIcon: Icon(Icons.book_rounded),
      label: 'Дневник',
    ),
    NavigationDestination(
      icon: Icon(Icons.timeline_rounded),
      label: 'Прогресс',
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
    final showLabels = MediaQuery.textScalerOf(context).scale(12) <= 16;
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
                          labelTextStyle: const WidgetStatePropertyAll(
                            TextStyle(fontSize: 11, color: FieldColors.text),
                          ),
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
                        height: showLabels ? 58 : 52,
                        elevation: 0,
                        backgroundColor: Colors.transparent,
                        indicatorColor: Colors.transparent,
                        labelBehavior: showLabels
                            ? NavigationDestinationLabelBehavior.alwaysShow
                            : NavigationDestinationLabelBehavior.alwaysHide,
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
