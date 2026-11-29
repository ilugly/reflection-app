import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'help_layout.dart';
import 'practice_plan.dart';
import 'practice_reminders.dart';

typedef UpdatePracticeProgram = Future<PracticeProgram> Function(
  PracticeProgram Function(PracticeProgram) change,
);

class PracticeCalendarPage extends StatefulWidget {
  const PracticeCalendarPage({
    super.key,
    required this.initial,
    required this.onUpdate,
    required this.reminders,
    required this.calendarDate,
    this.initialDate,
  });

  final PracticeProgram initial;
  final UpdatePracticeProgram onUpdate;
  final PracticeReminders reminders;
  final ValueListenable<String> calendarDate;
  final DateTime? initialDate;

  @override
  State<PracticeCalendarPage> createState() => _PracticeCalendarPageState();
}

class _PracticeCalendarPageState extends State<PracticeCalendarPage> {
  late PracticeProgram _program = widget.initial;
  late DateTime? _selected = widget.initialDate;
  bool _upcoming = false;
  bool _busy = false;
  int _count = 7;

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on _ReminderDenied {
      _showMessage(
        'Разрешите уведомления для «Поля зрения» в настройках устройства.',
      );
    } catch (_) {
      _showMessage('Не удалось выполнить действие. Попробуйте ещё раз.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _update(PracticeProgram Function(PracticeProgram) change) async {
    final updated = await widget.onUpdate(change);
    if (mounted) setState(() => _program = updated);
  }

  Future<void> _move(DateTime source) async {
    final now = DateTime.now();
    final choices = [
      for (var offset = 0; offset <= 28; offset++)
        if (_program.canMove(source, planDay(now, offset), now))
          planDay(now, offset),
    ];
    if (choices.isEmpty) {
      _showMessage('В ближайшие 28 дней нет подходящих дат для переноса.');
      return;
    }
    final target = await showDialog<DateTime>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('На какой день перенести?'),
        children: [
          for (final day in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(day),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(DateFormat.MMMMEEEEd('ru').format(day)),
                  if (_program.day(day, now).planned)
                    const Text('На этот день останется одно занятие.'),
                ],
              ),
            ),
        ],
      ),
    );
    if (target != null) {
      await _update((program) => program.move(source, target, DateTime.now()));
      if (mounted) setState(() => _selected = target);
    }
  }

  Future<void> _remind(DateTime date) async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 18, minute: 0),
      helpText: 'Время напоминания',
    );
    if (time == null || !mounted) return;
    final reminder = PracticeReminder(
      planDate(date),
      time.hour * 60 + time.minute,
    );
    final now = DateTime.now();
    if (!reminder.localTime.isAfter(now)) {
      _showMessage('Выберите время, которое ещё не наступило.');
      return;
    }
    if (!await widget.reminders.requestPermission()) {
      throw const _ReminderDenied();
    }
    await _update((program) => program.setReminder(reminder, DateTime.now()));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.calendarDate,
    builder: (context, _, _) => _calendar(DateTime.now()),
  );

  Widget _calendar(DateTime now) {
    final selected = _selected;
    if (selected != null) return _dayPage(selected, now);

    final dates = [
      for (var index = 0; index < _count; index++)
        planDay(now, _upcoming ? index : -index),
    ];
    final states = dates.map((date) => _program.day(date, now));
    final scheduled = states.where((state) => state.planned);
    final done = scheduled
        .where((state) => state.status == PracticeDayStatus.done)
        .length;
    final spontaneous = states.where((state) => state.spontaneous).length;
    final unmarked = scheduled
        .where((state) => state.status == PracticeDayStatus.unmarked)
        .length;
    return HelpPage(
      title: 'Календарь практики',
      children: [
        HelpHeading(_program.active!.goal),
        Wrap(
          spacing: 8,
          children: [
            for (final days in [7, 28])
              ChoiceChip(
                label: Text('$days дней'),
                selected: _count == days,
                onSelected: (_) => setState(() => _count = days),
              ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Прошедшие'),
              selected: !_upcoming,
              onSelected: (_) => setState(() => _upcoming = false),
            ),
            ChoiceChip(
              label: const Text('Предстоящие'),
              selected: _upcoming,
              onSelected: (_) => setState(() => _upcoming = true),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (!_upcoming) ...[
          Text(
            scheduled.isEmpty
                ? 'За этот период нет назначенных занятий.'
                : 'Выполнено $done из ${scheduled.length}',
          ),
          if (unmarked > 0) Text('Без отметки: $unmarked'),
          if (spontaneous > 0) Text('Выполнено вне расписания: $spontaneous'),
        ],
        TextButton(
          onPressed: _busy
              ? null
              : () => _perform(
                  () => _update(
                    (program) => program.setPaused(
                      DateTime.now(),
                      !program.calendar.isPaused,
                    ),
                  ),
                ),
          child: Text(
            _program.calendar.isPaused
                ? 'Возобновить план'
                : 'Поставить план на паузу',
          ),
        ),
        for (final date in dates)
          HelpLink(
            planDate(date) == planDate(now)
                ? 'Сегодня'
                : DateFormat.MMMMEEEEd('ru').format(date),
            _program.day(date, now).status.label,
            () => setState(() => _selected = date),
          ),
      ],
    );
  }

  Widget _dayPage(DateTime date, DateTime now) {
    final state = _program.day(date, now);
    final future = planDate(date).compareTo(planDate(now)) > 0;
    final marked =
        state.status == PracticeDayStatus.done ||
        state.status == PracticeDayStatus.skipped;
    final canEdit =
        !future &&
        (marked ||
            state.status == PracticeDayStatus.unmarked ||
            (state.status == PracticeDayStatus.free &&
                _program.active?.scheduleOn(date) != null));
    final reminder = _program.calendar.reminder;
    final hasReminder =
        reminder != null &&
        reminder.date == planDate(date) &&
        reminder.localTime.isAfter(now);
    final directEntry = widget.initialDate != null;
    return PopScope<void>(
      canPop: directEntry && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy && !directEntry) setState(() => _selected = null);
      },
      child: HelpPage(
        title: 'Календарь практики',
        children: [
          HelpHeading(DateFormat.MMMMEEEEd('ru').format(date)),
          Text(state.status.label),
          if (state.movedTo case final target?)
            Text(
              'Новая дата: ${DateFormat.MMMMd('ru').format(parsePlanDate(target))}',
            ),
          const SizedBox(height: 16),
          if (canEdit && state.status != PracticeDayStatus.done)
            FilledButton(
              onPressed: _busy
                  ? null
                  : () => _perform(
                      () => _update(
                        (program) =>
                            program.setMark(date, PracticeDayStatus.done),
                      ),
                    ),
              child: const Text('Отметить выполненным'),
            ),
          if (canEdit &&
              state.planned &&
              state.status != PracticeDayStatus.skipped)
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _perform(
                      () => _update(
                        (program) =>
                            program.setMark(date, PracticeDayStatus.skipped),
                      ),
                    ),
              child: const Text('Отметить пропуск'),
            ),
          if (marked)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _perform(
                      () => _update((program) => program.setMark(date, null)),
                    ),
              child: const Text('Убрать отметку'),
            ),
          if (state.planned && !marked && !_program.calendar.isPaused)
            OutlinedButton(
              onPressed: _busy ? null : () => _perform(() => _move(date)),
              child: const Text('Перенести'),
            ),
          if (hasReminder) ...[
            Text(
              'Напоминание в ${DateFormat.Hm('ru').format(reminder.localTime)}',
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _perform(
                      () => _update(
                        (program) => program.setReminder(null, DateTime.now()),
                      ),
                    ),
              child: const Text('Отменить напоминание'),
            ),
          ] else if (_program.canRemind(date, now) &&
              planDate(date).compareTo(planDate(now)) >= 0)
            TextButton(
              onPressed: _busy ? null : () => _perform(() => _remind(date)),
              child: Text(
                reminder != null && reminder.localTime.isAfter(now)
                    ? 'Заменить напоминание'
                    : 'Напомнить',
              ),
            ),
          if (!directEntry)
            TextButton(
              onPressed: _busy ? null : () => setState(() => _selected = null),
              child: const Text('К дням календаря'),
            ),
        ],
      ),
    );
  }
}

class _ReminderDenied implements Exception {
  const _ReminderDenied();
}
