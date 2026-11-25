import 'dart:math';

final class Draft {
  Draft._({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.exerciseVersion,
    required Map<String, String> answers,
  }) : answers = Map.unmodifiable(answers);

  static const situationKey = 'situation';
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int exerciseVersion;
  final Map<String, String> answers;

  String get situation => answers[situationKey] ?? '';

  factory Draft.start(String situation) {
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
      answers: {situationKey: situation},
    );
  }

  Draft withSituation(String situation) => Draft._(
    id: id,
    createdAt: createdAt,
    updatedAt: DateTime.now().toUtc(),
    exerciseVersion: exerciseVersion,
    answers: {...answers, situationKey: situation},
  );

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'id': id,
    'state': 'draft',
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'exerciseVersion': exerciseVersion,
    'answers': answers,
  };

  factory Draft.fromJson(Map<String, dynamic> json) {
    if (json case {
      'schemaVersion': 1,
      'id': final String id,
      'state': 'draft',
      'createdAt': final String created,
      'updatedAt': final String updated,
      'exerciseVersion': final int version,
      'answers': final Map<String, dynamic> answers,
    }) {
      final createdAt = DateTime.tryParse(created);
      final updatedAt = DateTime.tryParse(updated);
      if (id.isNotEmpty &&
          version > 0 &&
          createdAt != null &&
          updatedAt != null &&
          answers.values.every((value) => value is String)) {
        return Draft._(
          id: id,
          createdAt: createdAt.toUtc(),
          updatedAt: updatedAt.toUtc(),
          exerciseVersion: version,
          answers: answers.cast<String, String>(),
        );
      }
    }
    throw const FormatException('Некорректный формат черновика.');
  }
}
