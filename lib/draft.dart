import 'dart:math';

final class Draft {
  Draft._({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.exerciseVersion,
    required this.activityId,
    required this.completed,
    required Map<String, String> answers,
  }) : answers = Map.unmodifiable(answers);

  static const situationKey = 'situation';
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int exerciseVersion;
  // Absent on the original thought records.
  final String? activityId;
  final bool completed;
  final Map<String, String> answers;

  String answer(String key) => answers[key] ?? '';
  String get situation => answer(situationKey);

  factory Draft.start(String situation, {String? activityId}) {
    final now = DateTime.now().toUtc();
    final random = Random.secure();
    final id = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return Draft._(
      id: id,
      createdAt: now,
      updatedAt: now,
      exerciseVersion: 1,
      activityId: activityId,
      completed: false,
      answers: {situationKey: situation},
    );
  }

  Draft withSituation(String situation) => withAnswer(situationKey, situation);

  Draft withAnswer(String key, String value) {
    final updated = {...answers, key: value};
    if (key != situationKey && value.trim().isEmpty) updated.remove(key);
    return _edited(updated, completed);
  }

  Draft complete() => completed ? this : _edited(answers, true);

  Draft _edited(Map<String, String> updatedAnswers, bool isComplete) => Draft._(
    id: id,
    createdAt: createdAt,
    updatedAt: DateTime.now().toUtc(),
    exerciseVersion: exerciseVersion,
    activityId: activityId,
    completed: isComplete,
    answers: updatedAnswers,
  );

  Map<String, dynamic> toJson() => {
    'schemaVersion': activityId == null ? 1 : 2,
    if (activityId != null) 'activityId': activityId,
    'id': id,
    'state': completed ? 'completed' : 'draft',
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'exerciseVersion': exerciseVersion,
    'answers': answers,
  };

  factory Draft.fromJson(Map<String, dynamic> json) {
    if (json case {
      'schemaVersion': final int schema,
      'id': final String id,
      'state': final String state,
      'createdAt': final String created,
      'updatedAt': final String updated,
      'exerciseVersion': final int version,
      'answers': final Map<String, dynamic> answers,
    }) {
      final createdAt = DateTime.tryParse(created);
      final updatedAt = DateTime.tryParse(updated);
      final activity = json['activityId'];
      if (((schema == 1 && activity == null) ||
              (schema == 2 && activity is String && activity.isNotEmpty)) &&
          (state == 'draft' || state == 'completed') &&
          id.isNotEmpty &&
          version > 0 &&
          createdAt != null &&
          updatedAt != null &&
          answers.values.every((value) => value is String)) {
        return Draft._(
          id: id,
          createdAt: createdAt.toUtc(),
          updatedAt: updatedAt.toUtc(),
          exerciseVersion: version,
          activityId: activity as String?,
          completed: state == 'completed',
          answers: answers.cast<String, String>(),
        );
      }
    }
    throw const FormatException('Некорректный формат черновика.');
  }
}
