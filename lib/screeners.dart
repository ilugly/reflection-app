import 'practices.dart';

enum Screener {
  anxiety('GAD-2', 'Тревога', Concern.worry, [
    'Вы нервничали, тревожились или испытывали сильный стресс',
    'Вы были неспособны успокоиться или контролировать свое волнение',
  ]),
  mood('PHQ-2', 'Сниженное настроение', Concern.mood, [
    'Вам не хотелось ничего делать',
    'У Вас было плохое настроение, Вы были подавлены или испытывали чувство безысходности',
  ]);

  const Screener(this.id, this.title, this.concern, this.questions);
  final String id;
  final String title;
  final Concern concern;
  final List<String> questions;
  static const frequencies = [
    'Ни разу',
    'Несколько дней',
    'Более недели',
    'Почти каждый день',
  ];

  int score(List<int> answers) {
    if (answers.length != questions.length ||
        answers.any((value) => value < 0 || value >= frequencies.length)) {
      throw ArgumentError('Для подсчёта нужен ответ на каждый вопрос.');
    }
    return answers.fold(0, (sum, value) => sum + value);
  }

  String interpretation(int score) => score >= 3
      ? 'По этой шкале стоит обсудить симптомы со специалистом. Можно начать с терапевта и рассказать, что происходило в последние две недели и как это влияло на вашу жизнь.'
      : 'Результат ниже скринингового порога. Если состояние вас беспокоит или мешает обычным делам, об этом стоит поговорить со специалистом при любом балле.';
}
