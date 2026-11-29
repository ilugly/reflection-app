enum PlanTopic {
  worry('Тревога и беспокойство', 'problem_solving'),
  mood('Мало сил и интереса', 'activation');

  const PlanTopic(this.label, this.practiceId);
  final String label;
  final String practiceId;
}

enum PlanRhythm {
  asNeeded('По ситуации'),
  selectedDays('По выбранным дням'),
  daily('Ежедневно'),
  withSpecialist('По плану со специалистом');

  const PlanRhythm(this.label);
  final String label;

  bool get usesWeekdays => this == selectedDays || this == withSpecialist;
}

String planDate(DateTime date) => date.toIso8601String().split('T').first;

DateTime planDay(DateTime date, [int offset = 0]) =>
    DateTime.utc(date.year, date.month, date.day + offset);

DateTime parsePlanDate(String value) {
  final day = DateTime.tryParse('${value}T00:00:00Z');
  if (day == null || planDate(day) != value) throw const FormatException();
  return day;
}

class PracticeSchedule {
  PracticeSchedule(this.rhythm, Iterable<int> weekdays, this.moment)
    : weekdays = Set.unmodifiable(weekdays);

  final PlanRhythm rhythm;
  final Set<int> weekdays;
  final String moment;

  bool includes(DateTime date) =>
      !rhythm.usesWeekdays || weekdays.contains(date.weekday);

  factory PracticeSchedule.fromJson(Map<String, dynamic> json) {
    final rhythm = PlanRhythm.values.byName(json['rhythm'] as String);
    final days = (json['weekdays'] as List).cast<int>().toSet();
    if (days.any((day) => day < DateTime.monday || day > DateTime.sunday) ||
        (rhythm.usesWeekdays && days.isEmpty)) {
      throw const FormatException();
    }
    return PracticeSchedule(rhythm, days, json['moment'] as String);
  }

  Map<String, Object> toJson() => {
    'rhythm': rhythm.name,
    'weekdays': weekdays.toList()..sort(),
    'moment': moment,
  };
}

class PracticePlan {
  PracticePlan({
    required this.id,
    required this.topic,
    required this.goal,
    required this.step,
    required this.shortStep,
    required String startsOn,
    required PracticeSchedule schedule,
  }) : _schedules = {startsOn: schedule};

  PracticePlan._({
    required this.id,
    required this.topic,
    required this.goal,
    required this.step,
    required this.shortStep,
    required Map<String, PracticeSchedule> schedules,
  }) : _schedules = Map.unmodifiable(schedules);

  final int id;
  final PlanTopic topic;
  final String goal;
  final String step;
  final String shortStep;
  final Map<String, PracticeSchedule> _schedules;

  PracticeSchedule get schedule => _schedules.values.last;

  PracticeSchedule? scheduleOn(DateTime date) {
    final day = planDate(date);
    PracticeSchedule? match;
    for (final entry in _schedules.entries) {
      if (entry.key.compareTo(day) > 0) break;
      match = entry.value;
    }
    return match;
  }

  bool includes(DateTime date) => scheduleOn(date)?.includes(date) ?? false;

  PracticePlan reschedule(PracticeSchedule updated, DateTime today) {
    final tomorrow = planDate(planDay(today, 1));
    return PracticePlan._(
      id: id,
      topic: topic,
      goal: goal,
      step: step,
      shortStep: shortStep,
      schedules: {
        for (final entry in _schedules.entries)
          if (entry.key.compareTo(tomorrow) < 0) entry.key: entry.value,
        tomorrow: updated,
      },
    );
  }

  factory PracticePlan.fromJson(Map<String, dynamic> json) {
    final items = json['schedules'] as Map<String, dynamic>;
    if (items.isEmpty) throw const FormatException();
    final dates = items.keys.toList()..sort();
    for (final date in dates) {
      parsePlanDate(date);
    }
    return PracticePlan._(
      id: json['id'] as int,
      topic: PlanTopic.values.byName(json['topic'] as String),
      goal: json['goal'] as String,
      step: json['step'] as String,
      shortStep: json['shortStep'] as String,
      schedules: {
        for (final date in dates)
          date: PracticeSchedule.fromJson(items[date] as Map<String, dynamic>),
      },
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'topic': topic.name,
    'goal': goal,
    'step': step,
    'shortStep': shortStep,
    'schedules': _schedules.map(
      (date, schedule) => MapEntry(date, schedule.toJson()),
    ),
  };
}

enum PracticeDayStatus {
  done('Выполнено'),
  unmarked('Без отметки'),
  upcoming('Запланировано'),
  skipped('Пропущено'),
  paused('Пауза'),
  moved('Перенесено'),
  free('Свободный день');

  const PracticeDayStatus(this.label);
  final String label;
}

typedef PracticeDay = ({
  PracticeDayStatus status,
  bool planned,
  bool spontaneous,
  String? movedTo,
});

class PracticeReminder {
  const PracticeReminder(this.date, this.minutes);

  final String date;
  final int minutes;

  DateTime get localTime {
    final day = parsePlanDate(date);
    return DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);
  }

  factory PracticeReminder.fromJson(Map<String, dynamic> json) {
    final date = json['date'] as String;
    parsePlanDate(date);
    final minutes = json['minutes'] as int;
    if (minutes < 0 || minutes >= 1440) throw const FormatException();
    return PracticeReminder(date, minutes);
  }

  Map<String, Object> toJson() => {'date': date, 'minutes': minutes};
}

class PracticeCalendar {
  const PracticeCalendar.empty()
    : skipped = const {},
      moves = const {},
      pauses = const {},
      reminder = null;

  PracticeCalendar({
    Set<String> skipped = const {},
    Map<String, String> moves = const {},
    Map<String, String?> pauses = const {},
    this.reminder,
  }) : skipped = Set.unmodifiable(skipped),
       moves = Map.unmodifiable(moves),
       pauses = Map.unmodifiable(pauses);

  final Set<String> skipped;
  final Map<String, String> moves;
  // Inclusive start, exclusive end. A null end is an ongoing pause.
  final Map<String, String?> pauses;
  final PracticeReminder? reminder;

  bool get isPaused => pauses.containsValue(null);

  bool pausedOn(String date) => pauses.entries.any(
    (pause) =>
        pause.key.compareTo(date) <= 0 &&
        (pause.value == null || date.compareTo(pause.value!) < 0),
  );

  PracticeCalendar copyWith({
    Set<String>? skipped,
    Map<String, String>? moves,
    Map<String, String?>? pauses,
  }) => PracticeCalendar(
    skipped: skipped ?? this.skipped,
    moves: moves ?? this.moves,
    pauses: pauses ?? this.pauses,
    reminder: reminder,
  );

  PracticeCalendar withReminder(PracticeReminder? value) => PracticeCalendar(
    skipped: skipped,
    moves: moves,
    pauses: pauses,
    reminder: value,
  );

  factory PracticeCalendar.fromJson(Map<String, dynamic> json) {
    final skipped = (json['skipped'] as List).cast<String>().toSet();
    final moves = (json['moves'] as Map<String, dynamic>)
        .cast<String, String>();
    final pauses = (json['pauses'] as Map<String, dynamic>)
        .cast<String, String?>();
    final starts = pauses.keys.toList()..sort();
    for (final date in [
      ...skipped,
      ...moves.keys,
      ...moves.values,
      ...starts,
      ...pauses.values.nonNulls,
    ]) {
      parsePlanDate(date);
    }
    if (moves.values.toSet().length != moves.length ||
        moves.entries.any((move) => move.key == move.value) ||
        moves.values.any(moves.containsKey)) {
      throw const FormatException();
    }
    for (var index = 0; index < starts.length; index++) {
      final start = starts[index];
      final end = pauses[start];
      final last = index == starts.length - 1;
      if (end == null
          ? !last
          : end.compareTo(start) <= 0 ||
                (!last && end.compareTo(starts[index + 1]) > 0)) {
        throw const FormatException();
      }
    }
    final reminder = json['reminder'] as Map<String, dynamic>?;
    return PracticeCalendar(
      skipped: skipped,
      moves: moves,
      pauses: pauses,
      reminder: reminder == null ? null : PracticeReminder.fromJson(reminder),
    );
  }

  Map<String, Object?> toJson() => {
    'skipped': skipped.toList()..sort(),
    'moves': moves,
    'pauses': pauses,
    'reminder': reminder?.toJson(),
  };
}

class PracticeProgram {
  const PracticeProgram.empty()
    : dismissed = false,
      active = null,
      completions = const {},
      calendar = const PracticeCalendar.empty();

  PracticeProgram({
    required this.dismissed,
    required this.active,
    required Map<int, Set<String>> completions,
    this.calendar = const PracticeCalendar.empty(),
  }) : completions = Map.unmodifiable(
         completions.map((id, dates) => MapEntry(id, Set.unmodifiable(dates))),
       );

  final bool dismissed;
  final PracticePlan? active;
  final Map<int, Set<String>> completions;
  final PracticeCalendar calendar;

  bool completed(PracticePlan plan, DateTime date) =>
      completions[plan.id]?.contains(planDate(date)) ?? false;

  PracticeDay day(DateTime date, DateTime today) {
    final plan = active;
    final key = planDate(date);
    final schedule = plan?.scheduleOn(date);
    final movedTo = calendar.moves[key];
    final done = plan != null && completed(plan, date);
    final skipped = calendar.skipped.contains(key);
    final paused = calendar.pausedOn(key);
    final scheduled =
        calendar.moves.containsValue(key) ||
        (schedule != null &&
            schedule.rhythm != PlanRhythm.asNeeded &&
            schedule.includes(date) &&
            movedTo == null);
    final planned = scheduled && (!paused || done || skipped);
    final status = switch ((done, skipped, movedTo, paused, planned)) {
      (true, _, _, _, _) => PracticeDayStatus.done,
      (_, true, _, _, _) => PracticeDayStatus.skipped,
      (_, _, String(), _, _) => PracticeDayStatus.moved,
      (_, _, _, true, _) => PracticeDayStatus.paused,
      (_, _, _, _, true) =>
        key.compareTo(planDate(today)) > 0
            ? PracticeDayStatus.upcoming
            : PracticeDayStatus.unmarked,
      _ => PracticeDayStatus.free,
    };
    return (
      status: status,
      planned: planned,
      spontaneous: done && !planned,
      movedTo: movedTo,
    );
  }

  bool canStartOn(DateTime date) {
    final state = day(date, date);
    return state.status == PracticeDayStatus.unmarked ||
        state.status == PracticeDayStatus.done ||
        (state.status == PracticeDayStatus.free &&
            active?.scheduleOn(date)?.rhythm == PlanRhythm.asNeeded);
  }

  PracticeProgram withPlan(PracticePlan plan) {
    if (active?.id == plan.id) return _updated(plan: plan);
    return PracticeProgram(
      dismissed: true,
      active: plan,
      completions: completions,
    );
  }

  PracticeProgram dismiss() => dismissed
      ? this
      : PracticeProgram(
          dismissed: true,
          active: active,
          completions: completions,
          calendar: calendar,
        );

  PracticeProgram complete(int planId, DateTime date, {bool firstTry = false}) {
    final plan = active;
    final state = day(date, date).status;
    if (plan == null ||
        plan.id != planId ||
        completed(plan, date) ||
        (state != PracticeDayStatus.skipped &&
            !canStartOn(date) &&
            !(firstTry &&
                state == PracticeDayStatus.free &&
                plan.scheduleOn(date) != null))) {
      return this;
    }
    return setMark(date, PracticeDayStatus.done);
  }

  PracticeProgram setMark(DateTime date, PracticeDayStatus? mark) {
    final plan = active;
    if (plan == null || plan.scheduleOn(date) == null) return this;
    final key = planDate(date);
    final state = day(date, date);
    if (state.status == PracticeDayStatus.paused ||
        state.status == PracticeDayStatus.moved ||
        (mark == PracticeDayStatus.skipped && !state.planned) ||
        state.status == mark ||
        (mark == null &&
            state.status != PracticeDayStatus.done &&
            state.status != PracticeDayStatus.skipped)) {
      return this;
    }
    final done = {...?completions[plan.id]}..remove(key);
    final skipped = {...calendar.skipped}..remove(key);
    if (mark == PracticeDayStatus.done) done.add(key);
    if (mark == PracticeDayStatus.skipped) skipped.add(key);
    return _updated(
      marks: {...completions, plan.id: done},
      changes: calendar.copyWith(skipped: skipped),
    );
  }

  bool canMove(DateTime source, DateTime target, DateTime today) {
    final from = planDate(source);
    final to = planDate(target);
    final start = day(source, today);
    final end = day(target, today);
    return start.planned &&
        (start.status == PracticeDayStatus.unmarked ||
            start.status == PracticeDayStatus.upcoming) &&
        to != from &&
        to.compareTo(planDate(today)) >= 0 &&
        !calendar.moves.containsValue(to) &&
        (end.status == PracticeDayStatus.free ||
            end.status == PracticeDayStatus.unmarked ||
            end.status == PracticeDayStatus.upcoming ||
            calendar.moves[to] == from) &&
        !calendar.isPaused;
  }

  PracticeProgram move(DateTime source, DateTime target, DateTime today) {
    if (!canMove(source, target, today)) return this;
    final from = planDate(source);
    final origin =
        calendar.moves.entries
            .where((move) => move.value == from)
            .firstOrNull
            ?.key ??
        from;
    final to = planDate(target);
    final moves = {...calendar.moves}..remove(origin);
    if (origin != to) moves[origin] = to;
    return _updated(changes: calendar.copyWith(moves: moves));
  }

  PracticeProgram setPaused(DateTime today, bool paused) {
    if (active == null || calendar.isPaused == paused) return this;
    final date = planDate(today);
    final pauses = {...calendar.pauses};
    if (paused) {
      // Reopening on the day a pause ended rejoins the two intervals.
      final prior = pauses.entries
          .where(
            (pause) =>
                pause.key.compareTo(date) <= 0 &&
                pause.value!.compareTo(date) >= 0,
          )
          .firstOrNull;
      pauses.removeWhere((start, _) => start.compareTo(date) >= 0);
      pauses[prior?.key ?? date] = null;
    } else {
      final start = pauses.entries
          .firstWhere((pause) => pause.value == null)
          .key;
      if (start.compareTo(date) >= 0) {
        pauses.remove(start);
      } else {
        pauses[start] = date;
      }
    }
    return _updated(changes: calendar.copyWith(pauses: pauses));
  }

  bool canRemind(DateTime date, DateTime now) {
    final state = day(date, now);
    return state.planned &&
        (state.status == PracticeDayStatus.unmarked ||
            state.status == PracticeDayStatus.upcoming);
  }

  PracticeProgram setReminder(PracticeReminder? reminder, DateTime now) {
    if (reminder != null &&
        (!canRemind(parsePlanDate(reminder.date), now) ||
            !reminder.localTime.isAfter(now))) {
      return this;
    }
    return _updated(changes: calendar.withReminder(reminder));
  }

  PracticeProgram _updated({
    PracticePlan? plan,
    Map<int, Set<String>>? marks,
    PracticeCalendar? changes,
  }) {
    final updated = PracticeProgram(
      dismissed: dismissed,
      active: plan ?? active,
      completions: marks ?? completions,
      calendar: changes ?? calendar,
    );
    final reminder = updated.calendar.reminder;
    if (reminder == null ||
        updated.canRemind(
          parsePlanDate(reminder.date),
          parsePlanDate(reminder.date),
        )) {
      return updated;
    }
    return PracticeProgram(
      dismissed: dismissed,
      active: updated.active,
      completions: updated.completions,
      calendar: updated.calendar.withReminder(null),
    );
  }

  factory PracticeProgram.fromJson(Map<String, dynamic> json) {
    final version = json['schemaVersion'];
    if (version != 1 && version != 2) throw const FormatException();
    final plan = json['active'] as Map<String, dynamic>?;
    final calendar = version == 1
        ? const PracticeCalendar.empty()
        : PracticeCalendar.fromJson(json['calendar'] as Map<String, dynamic>);
    final marks = (json['completions'] as Map<String, dynamic>).map((
      id,
      values,
    ) {
      final dates = (values as List).cast<String>().toSet();
      for (final date in dates) {
        parsePlanDate(date);
      }
      return MapEntry(int.parse(id), dates);
    });
    final active = plan == null ? null : PracticePlan.fromJson(plan);
    if (calendar.skipped.any(
      (day) => marks[active?.id]?.contains(day) ?? false,
    )) {
      throw const FormatException();
    }
    return PracticeProgram(
      dismissed: json['dismissed'] as bool,
      active: active,
      completions: marks,
      calendar: calendar,
    );
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': 2,
    'dismissed': dismissed,
    'active': active?.toJson(),
    'completions': completions.map(
      (id, dates) => MapEntry(id.toString(), dates.toList()..sort()),
    ),
    'calendar': calendar.toJson(),
  };
}
