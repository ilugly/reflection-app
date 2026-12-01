import 'practices.dart';

const _anxietyQuestions = [
  'Вы нервничали, тревожились или испытывали сильный стресс',
  'Вы были неспособны успокоиться или контролировать свое волнение',
];

const _moodQuestions = [
  'Вам не хотелось ничего делать',
  'У Вас было плохое настроение. Вы были подавлены или испытывали чувство безысходности',
];

const _phq8Questions = [
  ..._moodQuestions,
  'Вам было трудно заснуть, у Вас был прерывистый сон, или Вы слишком много спали',
  'Вы были утомлены, или у Вас было мало сил',
  'У Вас был плохой аппетит, или Вы переедали',
  'Вы плохо о себе думали: считали себя неудачником (неудачницей), или были в себе разочарованы, или считали, что подвели свою семью',
  'Вам было трудно сосредоточиться (например, на чтении газеты или на просмотре телепередач)',
  'Вы двигались или говорили настолько медленно, что окружающие это замечали? Или, наоборот, Вы были настолько суетливы или возбуждены, что двигались гораздо больше обычного',
];

const _shortScaleStudy = 'https://doi.org/10.1176/appi.psy.50.6.613';
const _gadForm =
    'https://projectteachny.org/app/uploads/2022/07/GAD7_Russian-for-Russia.pdf';
const _phqForm =
    'https://www.ecfs.eu/sites/default/files/general-content-files/working-groups/Mental%20Health/PHQ9_Russian%20for%20Russia.pdf';

enum Screener {
  anxiety(
    'GAD-2',
    'Тревога',
    Concern.worry,
    _anxietyQuestions,
    description: 'Быстрая проверка тревоги и трудностей с контролем волнения.',
    sourceNote: 'Первые два пункта русской версии GAD-7.',
    source: _gadForm,
    study: _shortScaleStudy,
    threshold: 3,
  ),
  mood(
    'PHQ-2',
    'Сниженное настроение',
    Concern.mood,
    _moodQuestions,
    description: 'Быстрая проверка настроения и интереса к обычным делам.',
    sourceNote: 'Первые два пункта русской версии PHQ-9.',
    source: _phqForm,
    study: _shortScaleStudy,
    threshold: 3,
  ),
  generalizedAnxiety(
    'GAD-7',
    'Симптомы тревоги',
    Concern.worry,
    [
      ..._anxietyQuestions,
      'Вы слишком сильно волновались по различным поводам',
      'Вам было трудно расслабиться',
      'Вы были настолько суетливы, что Вам было тяжело усидеть на месте',
      'Вы легко злились или раздражались',
      'Вы испытывали страх, словно должно произойти нечто ужасное',
    ],
    description: 'Как часто возникали тревога, напряжение и беспокойство.',
    sourceNote: 'Русская версия GAD-7. Р. Л. Спитцер, Дж. Б. У. Уильямс, К. Кронке и коллеги при поддержке Pfizer.',
    source: _gadForm,
    study: 'https://doi.org/10.1001/archinte.166.10.1092',
    threshold: 10,
    instruction:
        'Как часто Вас за последние 14 дней беспокоили следующие проблемы?',
  ),
  depressiveSymptoms(
    'PHQ-8',
    'Депрессивные симптомы',
    Concern.mood,
    _phq8Questions,
    description: 'Настроение, интерес к делам, сон, аппетит и силы.',
    sourceNote: 'Первые восемь пунктов русской версии PHQ-9. К. Кронке, Р. Л. Спитцер, Дж. Б. У. Уильямс и коллеги при поддержке Pfizer.',
    source: _phqForm,
    study: 'https://doi.org/10.1016/j.jad.2008.06.026',
    threshold: 10,
  ),
  depression(
    'PHQ-9',
    'Депрессивные симптомы',
    Concern.mood,
    [
      ..._phq8Questions,
      'Вас посещали мысли о том, что Вам лучше было бы умереть, или о том, чтобы причинить себе какой-нибудь вред',
    ],
    description:
        'Настроение, интерес к делам, сон, аппетит и силы за две недели.',
    instruction:
        'Как часто за последние 2 недели Вас беспокоили следующие проблемы?',
    sourceNote: 'Русская версия PHQ-9. К. Кронке, Р. Л. Спитцер, Дж. Б. У. Уильямс и коллеги при поддержке Pfizer.',
    source: _phqForm,
    study: 'https://doi.org/10.1046/j.1525-1497.2001.016009606.x',
    threshold: 10,
  ),
  wellBeing(
    'WHO-5',
    'Самочувствие',
    Concern.mood,
    [
      'Я чувствую себя бодрой(-ым) и в хорошем настроении',
      'Я чувствую себя спокойной(-ым) и раскованной(-ым).',
      'Я чувствую себя активной(-ым) и энергичной(-ым).',
      'Я просыпаюсь и чувствую себя свежей(-им) и отдохнувшей(-им).',
      'Каждый день со мной происходят вещи, представляющие для меня интерес.',
    ],
    description: 'Бодрость, спокойствие и интерес к жизни за две недели.',
    instruction: 'Как часто за последние две недели вы чувствовали себя так?',
    options: [
      'Никогда',
      'Некоторое время',
      'Менее половины времени',
      'Более половины времени',
      'Большую часть времени',
      'Всё время',
    ],
    multiplier: 4,
    sourceNote: 'Индекс общего самочувствия WHO-5. Русский перевод Psychiatric Research Unit, опубликованный ВОЗ. В приложении изменены инструкция, порядок вариантов ответа и оформление. CC BY-NC-SA 3.0 IGO.',
    source: 'https://cdn.who.int/media/docs/default-source/mental-health/who-5_russian.pdf?download=true',
    study: 'https://www.who.int/ru/publications/m/item/WHO-UCN-MSD-MHE-2024.01',
  ),
  selfEsteem(
    'RSES',
    'Самооценка',
    Concern.criticism,
    [
      'Я считаю, что у меня есть ценность как у человека, по меньшей мере наравне с другими.',
      'Я считаю, что у меня есть немало хороших качеств.',
      'В общем и целом я склонен считать себя неудачником (неудачницей).',
      'Я могу справляться с делами так же хорошо, как большинство людей.',
      'Мне кажется, что у меня мало поводов гордиться собой.',
      'Я отношусь к себе положительно.',
      'В целом меня устраивает то, какой я человек.',
      'Мне хотелось бы больше уважать себя.',
      'Иногда я чувствую, что от меня нет пользы.',
      'Порой мне кажется, что я ни на что не гожусь.',
    ],
    description: 'Как вы в целом относитесь к себе и оцениваете свои качества.',
    instruction: 'Насколько вы согласны с этим утверждением о себе?',
    options: [
      'Совсем не согласен',
      'Не согласен',
      'Согласен',
      'Полностью согласен',
    ],
    reversedItems: {3, 5, 8, 9, 10},
    sourceNote: 'Шкала самооценки Морриса Розенберга. Перевод для приложения по протоколу PhenX. Психометрические свойства этого перевода отдельно не проверялись.',
    source: 'https://www.phenxtoolkit.org/protocols/view/180901',
  );

  const Screener(
    this.id,
    this.title,
    this.concern,
    this.questions, {
    required this.description,
    required this.sourceNote,
    required this.source,
    this.study,
    this.threshold,
    this.instruction =
        'Как часто за последние две недели вас беспокоило следующее?',
    this.options = const [
      'Ни разу',
      'Несколько дней',
      'Более недели',
      'Почти каждый день',
    ],
    this.multiplier = 1,
    this.reversedItems = const {},
  });

  final String id;
  final String title;
  final Concern concern;
  final List<String> questions;
  final String description;
  final String instruction;
  final List<String> options;
  final int multiplier;
  final Set<int> reversedItems;
  final int? threshold;
  final String sourceNote;
  final String source;
  final String? study;

  static Screener? byId(String? id) =>
      values.where((scale) => scale.id == id).firstOrNull;

  int get maxScore => questions.length * (options.length - 1) * multiplier;

  bool acceptsScore(int score) =>
      score >= 0 && score <= maxScore && score % multiplier == 0;

  String get questionCount {
    final count = questions.length;
    return '$count ${count < 5 ? 'вопроса' : 'вопросов'}';
  }

  int score(List<int> answers) {
    if (answers.length != questions.length ||
        answers.any((value) => value < 0 || value >= options.length)) {
      throw ArgumentError('Для подсчёта нужен ответ на каждый вопрос.');
    }
    var total = 0;
    for (final (index, answer) in answers.indexed) {
      total += reversedItems.contains(index + 1)
          ? options.length - 1 - answer
          : answer;
    }
    return total * multiplier;
  }

  String? severity(int score) => switch (this) {
    depression || generalizedAnxiety => switch (score) {
      < 5 => 'Минимальные симптомы',
      < 10 => 'Лёгкие симптомы',
      < 15 => 'Умеренные симптомы',
      < 20 when this == depression => 'Умеренно выраженные симптомы',
      _ => 'Выраженные симптомы',
    },
    _ => null,
  };

  String interpretation(int score) {
    if (threshold case final cutoff?) {
      return score >= cutoff
          ? 'По этой шкале стоит обсудить симптомы со специалистом. Можно рассказать, что происходило в последние две недели и как это влияло на вашу жизнь.'
          : 'Результат ниже скринингового порога. Если состояние вас беспокоит или мешает обычным делам, об этом стоит поговорить со специалистом при любом балле.';
    }
    if (this == wellBeing) {
      return score < 50
          ? 'Ответы указывают на сниженное самочувствие за последние две недели. Такой результат стоит обсудить со специалистом.'
          : 'Более высокий балл отражает более частые ощущения бодрости, спокойствия и интереса в последние две недели. Балл можно сравнивать со своими результатами по этой же шкале.';
    }
    return 'Чем выше балл, тем позитивнее общее отношение к себе по вашим ответам. Вспомните, с какими утверждениями было труднее всего согласиться.';
  }

  String? get scoreGuide {
    if (threshold case final cutoff?) {
      return 'Ориентир для дополнительной оценки — от $cutoff баллов. Для диагноза нужна индивидуальная оценка специалиста.';
    }
    if (this == wellBeing) {
      return 'Сумма ответов умножается на четыре. Балл ниже 50 из 100 — ориентир для дополнительной оценки.';
    }
    return null;
  }
}
