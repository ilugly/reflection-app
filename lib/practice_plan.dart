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

String planDate(DateTime date) => DateTime(
  date.year,
  date.month,
  date.day,
).toIso8601String().split('T').first;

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
    final tomorrow = planDate(DateTime(today.year, today.month, today.day + 1));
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

class PracticeProgram {
  const PracticeProgram.empty()
    : dismissed = false,
      active = null,
      completions = const {};

  PracticeProgram({
    required this.dismissed,
    required this.active,
    required Map<int, Set<String>> completions,
  }) : completions = Map.unmodifiable(
         completions.map((id, dates) => MapEntry(id, Set.unmodifiable(dates))),
       );

  final bool dismissed;
  final PracticePlan? active;
  final Map<int, Set<String>> completions;

  bool completed(PracticePlan plan, DateTime date) =>
      completions[plan.id]?.contains(planDate(date)) ?? false;

  PracticeProgram withPlan(PracticePlan plan) =>
      PracticeProgram(dismissed: true, active: plan, completions: completions);

  PracticeProgram dismiss() => PracticeProgram(
    dismissed: true,
    active: active,
    completions: completions,
  );

  PracticeProgram complete(int planId, DateTime date, {bool firstTry = false}) {
    final plan = active;
    if (plan == null ||
        plan.id != planId ||
        (!plan.includes(date) &&
            !(firstTry && plan.scheduleOn(date) != null)) ||
        completed(plan, date)) {
      return this;
    }
    return PracticeProgram(
      dismissed: dismissed,
      active: plan,
      completions: {
        ...completions,
        planId: {...?completions[planId], planDate(date)},
      },
    );
  }

  factory PracticeProgram.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 1) throw const FormatException();
    final plan = json['active'] as Map<String, dynamic>?;
    return PracticeProgram(
      dismissed: json['dismissed'] as bool,
      active: plan == null ? null : PracticePlan.fromJson(plan),
      completions: (json['completions'] as Map<String, dynamic>).map(
        (id, dates) =>
            MapEntry(int.parse(id), (dates as List).cast<String>().toSet()),
      ),
    );
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': 1,
    'dismissed': dismissed,
    'active': active?.toJson(),
    'completions': completions.map(
      (id, dates) => MapEntry(id.toString(), dates.toList()..sort()),
    ),
  };
}
