import 'draft.dart';

enum ScenarioId {
  rumination,
  uncertainty,
  strengths,
  goodEnough,
  activity,
  energy,
  procrastination,
  priorities,
  decision,
  contact,
  pause,
  rehearsal,
  attention;

  String get activityId => 'focus_$name';
}

class FocusScenario {
  const FocusScenario(
    this.title,
    this.stages,
    this.source,
    this.sourceUrl, {
    this.followUp,
    this.relatedSource,
  });

  final String title;
  final List<ScenarioStage> stages;
  final String source;
  final String sourceUrl;
  final ScenarioStage? followUp;
  final (String, String)? relatedSource;
}

class ScenarioStage {
  const ScenarioStage(
    this.title,
    this.fields, {
    this.guidance,
    this.example,
    this.recall = const [],
  });

  final String title;
  final List<ScenarioField> fields;
  final String? guidance;
  final String? example;
  final List<String> recall;
}

class ScenarioField {
  const ScenarioField(
    this.key,
    this.question, {
    this.hint,
    this.options = const {},
    this.about,
  });

  final String key;
  final String question;
  final String? hint;
  final Map<String, String> options;
  final String? about;

  String display(String value) => options[value] ?? value;
}

const _cci =
    'https://www.cci.health.wa.gov.au/Resources/Looking-After-Yourself';
const _nhsProblems =
    'https://www.nhs.uk/every-mind-matters/mental-wellbeing-tips/self-help-cbt-techniques/problem-solving/';
const _amount = {'none': 'Почти ничего', 'some': 'Немного', 'much': 'Заметно'};

const pausePhrases = {
  'time':
      'Мне нужно немного времени. Давай вернёмся к этому через десять минут.',
  'care': 'Я хочу обсудить это спокойно. Дай мне десять минут, потом вернусь.',
  'message': 'Мне нужно подумать. Я отвечу чуть позже.',
};

const contactExamples = {
  'listen': 'Попросить близкого о десятиминутном звонке, чтобы вас выслушали.',
  'together': 'Позвать знакомого на короткую прогулку или предложить вместе выпить чай.',
  'around': 'Зайти ненадолго в знакомую группу или на привычное занятие.',
};

const focusScenarios = {
  ScenarioId.rumination: FocusScenario(
    'Выйти из прокручивания',
    [
      ScenarioStage(
        'Остановитесь на одном моменте',
        [
          ScenarioField(
            'moment',
            'Какой момент повторяется в голове?',
            hint: 'Я перебил коллегу.',
          ),
          ScenarioField(
            'facts',
            'Что именно тогда произошло?',
            hint: 'Коллега ещё говорил, а я начал отвечать.',
          ),
        ],
        example: '«Я всё испортил» → «Я перебил коллегу и не услышал конец его мысли».',
      ),
      ScenarioStage(
        'Есть ли здесь вопрос, на который можно получить ответ?',
        [
          ScenarioField(
            'question',
            'Если есть, запишите один вопрос',
            hint: 'Что коллега хотел добавить?',
          ),
          ScenarioField(
            'choice',
            'Как поступить с этим сейчас?',
            options: {
              'ask': 'Уточню позже',
              'enough': 'Я уже понял достаточно',
            },
          ),
          ScenarioField(
            'return',
            'К какому занятию вы вернётесь сейчас?',
            hint: 'Дочитаю главу.',
          ),
        ],
        guidance: 'Если хотите что-то уточнить, выберите, у кого и когда спросить. На этом можно остановиться.',
      ),
    ],
    'Watkins и соавт. · тренировка конкретного мышления',
    'https://pmc.ncbi.nlm.nih.gov/articles/PMC3359637/',
  ),
  ScenarioId.uncertainty: FocusScenario(
    'Оставить один вопрос открытым',
    [
      ScenarioStage(
        'Что хочется проверить ещё раз?',
        [
          ScenarioField(
            'situation_detail',
            'Какую проверку вы уже сделали?',
            hint: 'Посмотрел меню кафе перед выходом.',
          ),
          ScenarioField(
            'fear',
            'Чего вы опасаетесь?',
            hint: 'Вдруг в меню ничего не подойдёт.',
          ),
        ],
        guidance: 'Возьмите обычную бытовую ситуацию с небольшими последствиями, где нужная проверка уже сделана.',
      ),
      ScenarioStage(
        'Чем займётесь, пока вопрос открыт?',
        [
          ScenarioField(
            'next',
            'Одно занятие',
            hint: 'Соберусь и выйду на прогулку.',
          ),
        ],
        guidance: 'Сохраните первый шаг, чтобы вернуться к нему после попытки.',
      ),
    ],
    'CCI · принятие неопределённости',
    '$_cci/Worry-and-Rumination',
    followUp: ScenarioStage(
      'Как прошло?',
      [
        ScenarioField(
          'observed',
          'Что произошло?',
          hint: 'В кафе нашёл подходящее блюдо.',
        ),
        ScenarioField(
          'coping',
          'Как вы справились с тем, чего заранее не знали?',
          hint: 'Решил посмотреть, что будет, когда приду.',
        ),
      ],
      recall: ['situation_detail', 'fear', 'next'],
    ),
  ),
  ScenarioId.strengths: FocusScenario(
    'Заметить то, что я обычно обесцениваю',
    [
      ScenarioStage(
        'Вспомните один поступок за сегодня',
        [
          ScenarioField(
            'deed',
            'Что вы сегодня сделали?',
            hint: 'Вернулся к неприятному разговору и выслушал ответ.',
          ),
          ScenarioField(
            'quality',
            'Какое ваше качество в этом проявилось?',
            hint: 'Умею признавать свою часть ответственности.',
          ),
        ],
        guidance: 'Подойдёт обычный поступок, в который вы вложили усилие или внимание. Оба поля по желанию.',
      ),
    ],
    'CCI · самооценка и принятие своих качеств',
    '$_cci/Self-Esteem',
  ),
  ScenarioId.goodEnough: FocusScenario(
    'Сделать достаточно хорошо',
    [
      ScenarioStage(
        'Решите, когда дело будет готово',
        [
          ScenarioField(
            'task',
            'Какое дело хотите закончить?',
            hint: 'Отправить письмо о встрече.',
          ),
          ScenarioField(
            'standard',
            'Что будет достаточно хорошо?',
            hint: 'В письме есть дата, место и вопрос. Перечитаю один раз.',
          ),
          ScenarioField(
            'prediction',
            'Какой реакции или результата вы ждёте?',
            hint: 'Боюсь, что меня сочтут небрежным.',
          ),
        ],
        guidance: 'Выберите небольшое бытовое дело, где результат при необходимости легко поправить.',
      ),
    ],
    'CCI · изменение перфекционистского поведения',
    '$_cci/Perfectionism',
    followUp: ScenarioStage(
      'Сравните прогноз с итогом',
      [
        ScenarioField(
          'observed',
          'Какие последствия вы действительно заметили?',
          hint: 'Подтвердили время встречи.',
        ),
        ScenarioField(
          'result',
          'Что известно об итоге?',
          options: {
            'known': 'Уже что-то заметил',
            'unknown': 'Пока неизвестно',
          },
        ),
      ],
      recall: ['task', 'standard', 'prediction'],
    ),
  ),
  ScenarioId.activity: FocusScenario(
    'Понять, что даёт занятие',
    [
      ScenarioStage('Что вы уже сделали сегодня?', [
        ScenarioField('activity', 'Одно занятие', hint: 'Полил цветы.'),
      ], guidance: 'Подойдёт любое обычное занятие, даже совсем короткое.'),
      ScenarioStage(
        'Что вы заметили после занятия?',
        [
          ScenarioField(
            'pleasure',
            'Было ли в нём что-то приятное?',
            options: _amount,
          ),
          ScenarioField(
            'mastery',
            'Появилось ли ощущение «я справился»?',
            options: _amount,
          ),
          ScenarioField(
            'effort',
            'Сколько сил оно потребовало?',
            options: {'low': 'Мало', 'medium': 'Умеренно', 'high': 'Много'},
          ),
        ],
        example: 'Полил цветы. Радости почти не было, но заметил, что позаботился о них. Сил ушло мало.',
        recall: ['activity'],
      ),
    ],
    'NICE · поведенческая активация',
    'https://www.nice.org.uk/guidance/ng222/chapter/recommendations',
    relatedSource: ('CCI · дневник активности', '$_cci/Depression'),
  ),
  ScenarioId.energy: FocusScenario(
    'Освободить силы на ближайший час',
    [
      ScenarioStage('Какое дело сейчас забирает силы?', [
        ScenarioField(
          'task',
          'Одно предстоящее дело',
          hint: 'Приготовить ужин и сходить за покупками.',
        ),
        ScenarioField(
          'adjustment',
          'Что поможет снизить нагрузку?',
          options: {
            'shrink': 'Сократить объём',
            'move': 'Перенести дело',
            'help': 'Попросить помощи',
            'rest': 'Освободить время для отдыха',
          },
        ),
        ScenarioField(
          'plan',
          'Как это будет выглядеть в ближайший час?',
          hint: 'Приготовлю простую еду, а за покупками попрошу сходить партнёра.',
        ),
      ], guidance: 'Если усталость сохраняется, обсудите её с врачом.'),
    ],
    'NHS · планирование нагрузки и отдыха',
    'https://www.plymouthhospitals.nhs.uk/display-pil/pil-recognising-and-managing-fatigue-5846',
    followUp: ScenarioStage(
      'Оказалась ли такая нагрузка посильной?',
      [
        ScenarioField(
          'manageable',
          'Как прошло?',
          options: {
            'yes': 'Да, оказалось по силам',
            'partly': 'Отчасти',
            'no': 'Всё ещё тяжело',
            'unknown': 'Пока неясно',
          },
        ),
      ],
      recall: ['task', 'adjustment', 'plan'],
    ),
  ),
  ScenarioId.procrastination: FocusScenario(
    'Понять, почему я откладываю',
    [
      ScenarioStage('Вспомните один случай', [
        ScenarioField(
          'task',
          'Что вы собирались сделать?',
          hint: 'Открыть письмо.',
        ),
        ScenarioField(
          'before',
          'Что почувствовали или о чём подумали перед этим?',
          hint: 'Боялся увидеть замечание.',
        ),
      ]),
      ScenarioStage('Что случилось дальше?', [
        ScenarioField(
          'instead',
          'На что вы переключились?',
          hint: 'Открыл новости.',
        ),
        ScenarioField(
          'effect',
          'Как стало сразу и чуть позже?',
          hint: 'На минуту стало спокойнее, к вечеру беспокойство вернулось.',
        ),
      ]),
      ScenarioStage(
        'Что можно изменить в следующий раз?',
        [
          ScenarioField(
            'point',
            'Где проще всего что-то изменить?',
            options: {
              'task': 'Упростить само дело',
              'feeling': 'Сделать первый шаг, даже если тревожно',
              'switch': 'Убрать то, на что переключаюсь',
            },
          ),
          ScenarioField(
            'change',
            'Какой шаг вы попробуете?',
            hint: 'Открою письмо только для того, чтобы прочитать. Когда отвечать, решу потом.',
          ),
        ],
        recall: ['task', 'before', 'instead', 'effect'],
      ),
    ],
    'CCI · цикл прокрастинации',
    '$_cci/Procrastination',
  ),
  ScenarioId.priorities: FocusScenario(
    'Выбрать, чем заняться в ближайший час',
    [
      ScenarioStage(
        'Какие дела требуют внимания?',
        [
          ScenarioField('task1', 'Первое дело', hint: 'Подтвердить встречу.'),
          ScenarioField('task2', 'Второе дело', hint: 'Продолжить отчёт.'),
          ScenarioField(
            'task3',
            'Третье дело',
            hint: 'Уточнить время доставки.',
          ),
        ],
        guidance:
            'Назовите от одного до трёх дел. Оставьте лишние поля пустыми.',
      ),
      ScenarioStage(
        'Что произойдёт, если дело подождёт до завтра?',
        [
          ScenarioField('wait1', 'Если подождёт первое дело', about: 'task1'),
          ScenarioField('wait2', 'Если подождёт второе дело', about: 'task2'),
          ScenarioField('wait3', 'Если подождёт третье дело', about: 'task3'),
        ],
        guidance: 'Подумайте о реальном последствии для каждого дела, в том числе если ничего не изменится.',
      ),
      ScenarioStage(
        'Что сделаете в ближайший час?',
        [
          ScenarioField(
            'now',
            'Одно конкретное действие',
            hint: 'До трёх подтвержу встречу.',
          ),
          ScenarioField(
            'later',
            'Что будет с остальными делами?',
            hint: 'Отчёт продолжу завтра. Про доставку спрошу у партнёра.',
          ),
        ],
        recall: ['task1', 'wait1', 'task2', 'wait2', 'task3', 'wait3'],
        guidance: 'Для остальных дел решите, когда вернётесь к ним, кому передадите или от чего откажетесь.',
      ),
    ],
    'NHS · структурированное решение проблем',
    _nhsProblems,
  ),
  ScenarioId.decision: FocusScenario(
    'Принять обратимое решение',
    [
      ScenarioStage(
        'Что для вас важнее всего именно в этом выборе?',
        [
          ScenarioField(
            'first',
            'Первый вариант',
            hint: 'Утренняя группа рядом с домом.',
          ),
          ScenarioField(
            'second',
            'Второй вариант',
            hint: 'Вечерняя группа у работы.',
          ),
          ScenarioField(
            'criterion',
            'Что для вас важнее всего?',
            hint: 'Добираться без спешки.',
          ),
        ],
        guidance: 'Возьмите простой выбор с небольшими последствиями, где информации уже достаточно.',
      ),
      ScenarioStage(
        'Какое решение можно попробовать?',
        [
          ScenarioField(
            'choice',
            'Что вы попробуете?',
            options: {'first': 'Первый вариант', 'second': 'Второй вариант'},
          ),
          ScenarioField(
            'reversible',
            'Насколько легко изменить решение?',
            hint: 'После первого занятия можно перейти в другую группу.',
          ),
          ScenarioField(
            'review',
            'Когда имеет смысл его пересмотреть?',
            hint: 'После первого занятия, если расписание не подойдёт.',
          ),
        ],
        recall: ['first', 'second', 'criterion'],
      ),
    ],
    'NHS · сравнение вариантов и проверка решения',
    _nhsProblems,
  ),
  ScenarioId.contact: FocusScenario(
    'Выбрать подходящий контакт',
    [
      ScenarioStage('Какого общения вам сейчас не хватает?', [
        ScenarioField(
          'need',
          'Выберите, что сейчас ближе',
          options: {
            'listen': 'Чтобы меня выслушали',
            'together': 'Сделать что-то вместе',
            'around': 'Побыть среди знакомых людей',
          },
        ),
      ]),
      ScenarioStage('Какой небольшой шаг вам по силам?', [
        ScenarioField(
          'step',
          'Ваш шаг',
          hint: 'Напишу, удобно ли вечером созвониться на десять минут.',
        ),
      ], guidance: 'Выберите действие, которое зависит от вас.'),
    ],
    'Käll и соавт. · исследование интернет-КПТ при одиночестве',
    'https://pubmed.ncbi.nlm.nih.gov/32005340/',
    followUp: ScenarioStage(
      'Что получилось после попытки?',
      [
        ScenarioField(
          'tried',
          'Удалось ли сделать свой шаг?',
          options: {'yes': 'Да', 'partly': 'Частично', 'not_yet': 'Пока нет'},
        ),
        ScenarioField(
          'closeness',
          'Был ли в таком контакте момент близости?',
          options: {
            'yes': 'Да, был',
            'no': 'Не почувствовал',
            'no_contact': 'Контакт пока не состоялся',
          },
        ),
      ],
      recall: ['need', 'step'],
      guidance: 'Отправленное сообщение уже можно отметить как свой шаг, даже если ответа пока нет.',
    ),
  ),
  ScenarioId.pause: FocusScenario(
    'Заметить раздражение до ответа',
    [
      ScenarioStage('Что было до ответа?', [
        ScenarioField(
          'event',
          'Что произошло?',
          hint: 'Меня прервали посреди фразы.',
        ),
        ScenarioField(
          'signal',
          'Какой телесный сигнал появился первым?',
          hint: 'Я сжал челюсть.',
        ),
        ScenarioField(
          'impulse',
          'Что захотелось сделать?',
          hint: 'Перебить и ответить резче.',
        ),
      ]),
      ScenarioStage(
        'Подготовьте паузу на следующий раз',
        [
          ScenarioField(
            'moment',
            'В какой момент ещё можно взять паузу?',
            hint: 'Когда сжимаю челюсть и замечаю, что хочется перебить.',
          ),
          ScenarioField(
            'phrase',
            'Какую фразу вы готовы сказать?',
            options: pausePhrases,
          ),
          ScenarioField(
            'own_phrase',
            'Или напишите свою фразу',
            hint: 'Давай вернёмся к этому после обеда.',
          ),
        ],
        recall: ['signal', 'impulse'],
        guidance: 'Сохраните подсказку. В следующий раз она откроется по кнопке «Раздражён сейчас».',
      ),
    ],
    'NHS inform · ранние признаки раздражения и пауза',
    'https://www.nhsinform.scot/illnesses-and-conditions/mental-health/mental-health-self-help-guides/problems-with-anger-self-help-guide/',
  ),
  ScenarioId.rehearsal: FocusScenario(
    'Отрепетировать просьбу или отказ',
    [
      ScenarioStage(
        'Как вы хотите начать?',
        [
          ScenarioField(
            'type',
            'Что вы хотите сказать?',
            options: {'request': 'Попросить', 'refuse': 'Обозначить границу'},
          ),
          ScenarioField(
            'first_line',
            'Первая фраза',
            hint: 'Сегодня я не смогу задержаться.',
          ),
        ],
        guidance: 'Возьмите безопасный повседневный разговор, который можно прервать.',
      ),
      ScenarioStage(
        'Попробуйте следующую реплику',
        [
          ScenarioField(
            'reply',
            'Какую фразу вы готовы сказать, если будут настаивать?',
            hint: 'Сегодня не смогу. Давай договоримся на завтра.',
          ),
        ],
        recall: ['first_line'],
        guidance: 'Произнесите ответ про себя или запишите его здесь.',
      ),
    ],
    'CCI · уверенное общение и отказ',
    '$_cci/Assertiveness',
  ),
  ScenarioId.attention: FocusScenario(
    'Перенести внимание на разговор',
    [
      ScenarioStage(
        'Что хотите услышать от собеседника?',
        [
          ScenarioField(
            'target',
            'Одна задача на разговор',
            options: {
              'liked': 'Услышать, что собеседнику понравилось',
              'question': 'Задать вопрос по его последней фразе',
            },
          ),
          ScenarioField(
            'own_target',
            'Или своя задача',
            hint: 'Узнать, как он выбирал место для поездки.',
          ),
        ],
        guidance: 'Выберите обычный безопасный разговор. Если заметите, что снова следите за голосом или руками, вернитесь к словам собеседника.',
      ),
    ],
    'CCI · тренировка внимания при социальной тревоге',
    '$_cci/Social-Anxiety',
    followUp: ScenarioStage(
      'Что вы заметили в разговоре?',
      [
        ScenarioField(
          'learned',
          'Что вы узнали от собеседника?',
          hint: 'Ему понравилась прогулка вдоль реки.',
        ),
        ScenarioField(
          'reset',
          'Что помогло вернуться к его словам, когда внимание ушло на себя?',
          hint: 'Задал вопрос о том, что он только что сказал.',
        ),
      ],
      recall: ['target', 'own_target'],
    ),
  ),
};

ScenarioId? scenarioIdOf(Draft entry) => ScenarioId.values
    .where((id) => id.activityId == entry.activityId)
    .firstOrNull;

bool awaitsScenarioResult(Draft entry) {
  final followUp = focusScenarios[scenarioIdOf(entry)]?.followUp;
  return entry.completed &&
      followUp != null &&
      followUp.fields.every((field) => entry.answer(field.key).isEmpty);
}

const rememberedAtKey = 'remembered_at';
