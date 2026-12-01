import 'daily_record.dart';

enum EmotionGroup {
  familiar('Частые эмоции'),
  ease('Радость и спокойствие'),
  tension('Тревога и напряжение'),
  sadness('Грусть и уязвимость'),
  anger('Злость и раздражение'),
  other('Другие состояния');

  const EmotionGroup(this.label);
  final String label;
}

enum Emotion {
  joy('joy', 'Радость', EmotionGroup.familiar),
  calm('calm', 'Спокойствие', EmotionGroup.familiar),
  anxiety('anxiety', 'Тревога', EmotionGroup.familiar),
  sad('sadness', 'Грусть', EmotionGroup.familiar),
  irritated('irritation', 'Раздражение', EmotionGroup.familiar),
  unclear('unclear', 'Не могу определить', EmotionGroup.familiar),
  mixed('mixed', 'Смешанное состояние', EmotionGroup.familiar),
  interest('interest', 'Интерес', EmotionGroup.ease),
  gratitude('gratitude', 'Благодарность', EmotionGroup.ease),
  relief('relief', 'Облегчение', EmotionGroup.ease),
  fear('fear', 'Страх', EmotionGroup.tension),
  worry('worry', 'Беспокойство', EmotionGroup.tension),
  loneliness('loneliness', 'Одиночество', EmotionGroup.sadness),
  shame('shame', 'Стыд', EmotionGroup.sadness),
  guilt('guilt', 'Вина', EmotionGroup.sadness),
  anger('anger', 'Злость', EmotionGroup.anger),
  resentment('resentment', 'Обида', EmotionGroup.anger),
  surprise('surprise', 'Удивление', EmotionGroup.other),
  numbness('numbness', 'Отстранённость', EmotionGroup.other);

  const Emotion(this.id, this.label, this.group);
  final String id;
  final String label;
  final EmotionGroup group;

  static Emotion fromId(String id) =>
      values.firstWhere((emotion) => emotion.id == id);
}

enum EmotionContext {
  work('work', 'Работа'),
  studies('studies', 'Учёба'),
  social('social', 'Общение'),
  rest('rest', 'Отдых'),
  health('health', 'Здоровье'),
  custom('custom', 'Свой вариант');

  const EmotionContext(this.id, this.label);
  final String id;
  final String label;
}

class EmotionRecord implements DailyRecord {
  EmotionRecord({
    required this.stamp,
    required Set<Emotion> emotions,
    this.intensity,
    this.context,
    this.customContext = '',
    this.note = '',
  }) : emotions = Set.unmodifiable(emotions) {
    if (emotions.isEmpty ||
        (intensity != null && (intensity! < 1 || intensity! > 5)) ||
        (context == EmotionContext.custom) != customContext.trim().isNotEmpty) {
      throw const FormatException();
    }
  }

  @override
  final DailyStamp stamp;
  final Set<Emotion> emotions;
  final int? intensity;
  final EmotionContext? context;
  final String customContext;
  final String note;

  String get title => emotions.map((emotion) => emotion.label).join(', ');
  String? get contextLabel =>
      context == EmotionContext.custom ? customContext : context?.label;

  Map<String, Object?> toJson() => {
    ...stamp.toJson(),
    'emotions': emotions.map((emotion) => emotion.id).toList(),
    if (intensity != null) 'intensity': intensity,
    if (context != null) 'context': context!.id,
    if (customContext.isNotEmpty) 'customContext': customContext,
    if (note.isNotEmpty) 'note': note,
  };

  factory EmotionRecord.fromJson(Map<String, dynamic> json) {
    final ids = (json['emotions'] as List).cast<String>();
    final emotions = ids.map(Emotion.fromId).toSet();
    if (ids.length != emotions.length) throw const FormatException();
    final contextId = json['context'] as String?;
    return EmotionRecord(
      stamp: DailyStamp.fromJson(json),
      emotions: emotions,
      intensity: json['intensity'] as int?,
      context: contextId == null
          ? null
          : EmotionContext.values.firstWhere((item) => item.id == contextId),
      customContext: json['customContext'] as String? ?? '',
      note: json['note'] as String? ?? '',
    );
  }
}
