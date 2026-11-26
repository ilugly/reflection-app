import 'copy.dart';
import 'draft.dart';

class ExerciseStep {
  const ExerciseStep(
    this.key,
    this.question,
    this.hint,
    this.example, [
    this.guidance,
  ]);

  final String key;
  final String question;
  final String hint;
  final String example;
  final String? guidance;
}

const exerciseSteps = [
  ExerciseStep(
    Draft.situationKey,
    EditorCopy.question,
    EditorCopy.hint,
    EditorCopy.example,
  ),
  ExerciseStep(
    'emotion',
    'Что вы почувствовали?',
    'Можно назвать одну эмоцию',
    'Тревога.',
  ),
  ExerciseStep(
    'first_thought',
    'Какая мысль пришла первой?',
    'Запишите её своими словами',
    'Наверное, идея никому не понравилась.',
  ),
  ExerciseStep(
    'evidence_for',
    'Что говорит в пользу этой мысли?',
    'Вспомните, что вы заметили',
    'Ответов пока нет.',
  ),
  ExerciseStep(
    'evidence_against',
    'Что в неё не укладывается?',
    'Укажите факт, который трудно объяснить этой мыслью',
    'Сегодня у команды сдача проекта.',
  ),
  ExerciseStep(
    'alternative',
    'Как ещё это можно объяснить?',
    'Можно оставить несколько версий',
    'Я пока не знаю, что коллеги думают об идее.',
  ),
  ExerciseStep(
    'feeling_now',
    'Как вы себя чувствуете сейчас?',
    'Можно ответить парой слов',
    'Я всё ещё волнуюсь.',
  ),
];
