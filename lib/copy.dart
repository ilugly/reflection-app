abstract final class HomeCopy {
  static const question = 'Что вам сейчас\nпомогло бы?';
  static const invitation =
      'Можно выбрать упражнение, пройти короткий опросник или записать мысль.';
  static const write = 'Записать мысль';
  static const resume = 'Продолжить запись';
  static const entries = 'Мои записи';
  static const readError = 'Не удалось открыть черновик.';
}

abstract final class EditorCopy {
  static const question = 'Что произошло?';
  static const hint = 'Опишите ситуацию одной фразой';
  static const exampleAction = 'Показать пример';
  static const hideExample = 'Скрыть пример';
  static const example =
      'Отправил идею в рабочий чат. До вечера никто не ответил.';
  static const local = 'Черновик сохраняется на этом устройстве.';
  static const saving = 'Сохраняем…';
  static const saved = 'Сохранено на устройстве';
  static const saveError = 'Не удалось сохранить изменения.';
  static const retry = 'Повторить';
  static const done = 'Готово';
  static const details = 'Разобрать подробнее';
  static const next = 'Далее';
  static const skip = 'Пропустить';
  static const previous = 'Предыдущий вопрос';
  static String optional(int number, int total) =>
      'По желанию · $number из $total';
  static const back = 'На главную';
  static const blank =
      'Предыдущий текст сохранён. Можно вернуть его или написать заново.';
  static const restore = 'Вернуть текст';
}
