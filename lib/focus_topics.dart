import 'focus_scenarios.dart';

enum FocusGroup {
  thoughts('Мысли не дают покоя'),
  energy('Изменились настроение или силы'),
  tasks('Трудно справляться с делами'),
  people('Что-то задевает в общении');

  const FocusGroup(this.answer);
  final String answer;
}

class FocusChoice {
  const FocusChoice.scenario(this.label, this.scenario)
    : practiceId = null,
      immediate = false;

  const FocusChoice.practice(this.label, this.practiceId)
    : scenario = null,
      immediate = false;

  const FocusChoice.pause(this.label)
    : scenario = ScenarioId.pause,
      practiceId = null,
      immediate = true;

  final String label;
  final ScenarioId? scenario;
  final String? practiceId;
  final bool immediate;
}

class FocusTopic {
  const FocusTopic(
    this.title,
    this.group,
    this.signal,
    this.description,
    this.illustration,
    this.question,
    this.choices,
  );

  final String title;
  final FocusGroup group;
  final String signal;
  final String description;
  final String illustration;
  final String question;
  final List<FocusChoice> choices;
}

const focusTopics = [
  FocusTopic(
    'Тревога',
    FocusGroup.thoughts,
    'Всё время думаю, что может пойти не так',
    'Ожидание неприятностей может занять весь вечер, даже когда прямо сейчас ничего решать не нужно.',
    'anxiety',
    'Как тревога возвращается?',
    [
      FocusChoice.scenario(
        'Уже проверил, но хочется проверить ещё раз',
        ScenarioId.uncertainty,
      ),
      FocusChoice.practice(
        'Беспокойство отвлекает меня весь день',
        'worry_time',
      ),
    ],
  ),
  FocusTopic(
    'Апатия',
    FocusGroup.energy,
    'Мне почти ничего не хочется',
    'Когда трудно выбрать даже между простыми занятиями, можно начать с чего-то знакомого.',
    'apathy',
    'Откуда удобнее начать?',
    [
      FocusChoice.scenario(
        'Хочу понять, что дают привычные дела',
        ScenarioId.activity,
      ),
      FocusChoice.practice(
        'Хочу сделать хоть что-то небольшое',
        'five_minutes',
      ),
    ],
  ),
  FocusTopic(
    'Подавленность',
    FocusGroup.energy,
    'Дни стали тяжёлыми, мало что радует',
    'Когда настроение долго остаётся сниженным, могут выпадать даже приятные мелочи. Если это мешает обычной жизни, стоит обсудить своё состояние со специалистом.',
    'low_mood',
    'Что сейчас вам ближе?',
    [
      FocusChoice.scenario(
        'Трудно вспомнить, что даёт мне хоть немного сил или интереса',
        ScenarioId.activity,
      ),
      FocusChoice.practice('Знаю, по какому занятию скучаю', 'activation'),
    ],
  ),
  FocusTopic(
    'Мысли по кругу',
    FocusGroup.thoughts,
    'Снова прокручиваю один и тот же эпизод',
    'После разговора можно часами перебирать свои слова. Подробностей становится больше, а ясности столько же.',
    'rumination',
    'Что повторяется в голове?',
    [
      FocusChoice.scenario(
        'Снова прокручиваю то, что уже случилось',
        ScenarioId.rumination,
      ),
      FocusChoice.practice(
        'Снова думаю о том, что может случиться',
        'worry_time',
      ),
    ],
  ),
  FocusTopic(
    'Самокритика',
    FocusGroup.thoughts,
    'Ругаю себя за каждую ошибку',
    'Иногда один промах заслоняет всё, во что вы вложили усилие за день.',
    'criticism',
    'В какой момент особенно трудно?',
    [
      FocusChoice.practice('Строго сужу себя после ошибки', 'perspective'),
      FocusChoice.scenario(
        'Помню промахи и обесцениваю свои усилия',
        ScenarioId.strengths,
      ),
      FocusChoice.scenario(
        'Не могу закончить дело, всё ещё его улучшаю',
        ScenarioId.goodEnough,
      ),
    ],
  ),
  FocusTopic(
    'Истощение',
    FocusGroup.energy,
    'Даже обычный день забирает все силы',
    'Когда накопилась усталость, в привычном расписании может совсем не оставаться места на восстановление. Если усталость сохраняется, обсудите её с врачом.',
    'exhaustion',
    'Что сейчас требует больше всего сил?',
    [
      FocusChoice.scenario(
        'На ближайшие дела уже не хватает сил',
        ScenarioId.energy,
      ),
      FocusChoice.practice(
        'Есть одна проблема, которая регулярно отнимает силы',
        'problem_solving',
      ),
    ],
  ),
  FocusTopic(
    'Перегрузка',
    FocusGroup.tasks,
    'Всё кажется срочным одновременно',
    'Когда несколько дел требуют внимания, трудно решить, за какое взяться, а какое может подождать.',
    'overload',
    'С чем вы хотите разобраться?',
    [
      FocusChoice.scenario(
        'Несколько дел кажутся срочными прямо сейчас',
        ScenarioId.priorities,
      ),
      FocusChoice.practice(
        'Есть одна проблема, которую нужно разобрать подробнее',
        'problem_solving',
      ),
    ],
  ),
  FocusTopic(
    'Прокрастинация',
    FocusGroup.tasks,
    'Откладываю дело, хотя хочу его закончить',
    'Задача может казаться слишком большой. Иногда первый шаг понятен, а начать всё равно трудно.',
    'procrastination',
    'Где вы обычно застреваете?',
    [
      FocusChoice.practice('Не знаю, с чего начать', 'five_minutes'),
      FocusChoice.scenario(
        'Знаю, но каждый раз переключаюсь',
        ScenarioId.procrastination,
      ),
      FocusChoice.scenario(
        'Начал, но не могу остановиться на готовом',
        ScenarioId.goodEnough,
      ),
    ],
  ),
  FocusTopic(
    'Нерешительность',
    FocusGroup.tasks,
    'Застреваю между вариантами',
    'Поиск идеального варианта может затянуться, особенно если последствий пока не видно.',
    'indecision',
    'Чего вы ещё ждёте, чтобы выбрать?',
    [
      FocusChoice.scenario(
        'Информации уже достаточно, а я всё сравниваю',
        ScenarioId.decision,
      ),
      FocusChoice.practice(
        'Ещё нужно прояснить саму проблему',
        'problem_solving',
      ),
    ],
  ),
  FocusTopic(
    'Одиночество',
    FocusGroup.people,
    'Мне не хватает близкого общения',
    'Можно весь день быть среди людей и всё же скучать по разговору, в котором есть место для вас.',
    'loneliness',
    'Какой шаг сейчас пригодится?',
    [
      FocusChoice.scenario(
        'Хочу понять, какого общения мне не хватает',
        ScenarioId.contact,
      ),
      FocusChoice.practice(
        'Уже знаю, к какому совместному занятию хочу вернуться',
        'activation',
      ),
    ],
  ),
  FocusTopic(
    'Раздражение',
    FocusGroup.people,
    'Резко реагирую на слова и просьбы',
    'До резкого ответа могут появиться напряжённые плечи, сжатая челюсть или желание перебить.',
    'irritation',
    'Что вам нужно сейчас?',
    [
      FocusChoice.pause('Раздражён сейчас'),
      FocusChoice.scenario('Хочу разобраться после', ScenarioId.pause),
      FocusChoice.scenario(
        'Хочу спокойно попросить или обозначить границу',
        ScenarioId.rehearsal,
      ),
    ],
  ),
  FocusTopic(
    'Страх оценки',
    FocusGroup.people,
    'Боюсь показаться нелепым в разговоре',
    'Ожидание чужой оценки может мешать начать разговор или услышать собеседника.',
    'judgement',
    'Что труднее в разговоре?',
    [
      FocusChoice.practice('Я избегаю разговора', 'graded_steps'),
      FocusChoice.scenario(
        'Я разговариваю, но слежу за каждым своим словом',
        ScenarioId.attention,
      ),
      FocusChoice.scenario(
        'Хочу заранее подготовить просьбу или отказ',
        ScenarioId.rehearsal,
      ),
    ],
  ),
];
