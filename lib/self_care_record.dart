import 'daily_record.dart';

enum CareAction {
  rest('rest', 'Отдых'),
  movement('movement', 'Движение'),
  food('food', 'Еда и вода'),
  freshAir('fresh_air', 'Свежий воздух'),
  connection('connection', 'Общение'),
  boundary('boundary', 'Границы'),
  hobby('hobby', 'Любимое занятие');

  const CareAction(this.id, this.label);
  final String id;
  final String label;
}

class CareCategory {
  const CareCategory({required this.id, required this.label});

  final String id;
  final String label;

  Map<String, String> toJson() => {'id': id, 'label': label};

  factory CareCategory.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final label = json['label'] as String;
    if (!id.startsWith('custom.') || label.trim().isEmpty) {
      throw const FormatException();
    }
    return CareCategory(id: id, label: label);
  }
}

class CareRecord implements DailyRecord {
  const CareRecord({
    required this.stamp,
    required this.categoryId,
    this.note = '',
    this.gratitude = '',
  });

  @override
  final DailyStamp stamp;
  final String categoryId;
  final String note;
  final String gratitude;

  CareRecord withCategory(String id) => CareRecord(
    stamp: stamp,
    categoryId: id,
    note: note,
    gratitude: gratitude,
  );

  Map<String, Object> toJson() => {
    ...stamp.toJson(),
    'categoryId': categoryId,
    if (note.isNotEmpty) 'note': note,
    if (gratitude.isNotEmpty) 'gratitude': gratitude,
  };

  factory CareRecord.fromJson(Map<String, dynamic> json) => CareRecord(
    stamp: DailyStamp.fromJson(json),
    categoryId: json['categoryId'] as String,
    note: json['note'] as String? ?? '',
    gratitude: json['gratitude'] as String? ?? '',
  );
}

class CareJournal {
  CareJournal({
    List<CareRecord> entries = const [],
    List<CareCategory> customCategories = const [],
    this.dailyGoal,
  }) : entries = List.unmodifiable(entries),
       customCategories = List.unmodifiable(customCategories) {
    final ids = CareAction.values.map((action) => action.id).toSet();
    if (customCategories.any((category) => !ids.add(category.id)) ||
        entries.any((entry) => !ids.contains(entry.categoryId)) ||
        (dailyGoal != null && (dailyGoal! < 1 || dailyGoal! > 99))) {
      throw const FormatException();
    }
  }

  final List<CareRecord> entries;
  final List<CareCategory> customCategories;
  final int? dailyGoal;

  String labelFor(String id) =>
      CareAction.values.where((action) => action.id == id).firstOrNull?.label ??
      customCategories.firstWhere((category) => category.id == id).label;

  int countOn(DateTime localTime) {
    final day = civilDay(localTime);
    return entries.where((entry) => entry.stamp.day == day).length;
  }

  Map<String, Object?> toJson() => {
    'entries': entries.map((entry) => entry.toJson()).toList(),
    'customCategories': customCategories.map((item) => item.toJson()).toList(),
    'dailyGoal': ?dailyGoal,
  };

  factory CareJournal.fromJson(Map<String, dynamic> json) => CareJournal(
    entries: decodeDailyRecords(json['entries'] as List, CareRecord.fromJson),
    customCategories: (json['customCategories'] as List)
        .cast<Map<String, dynamic>>()
        .map(CareCategory.fromJson)
        .toList(),
    dailyGoal: json['dailyGoal'] as int?,
  );
}
