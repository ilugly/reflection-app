import 'dart:math';

/// A civil date, represented in UTC so day arithmetic is independent of DST.
DateTime civilDay(DateTime localTime) =>
    DateTime.utc(localTime.year, localTime.month, localTime.day);

class DailyStamp {
  const DailyStamp._(this.id, this.createdAt, this.day);

  factory DailyStamp.start(DateTime localTime) {
    final random = Random.secure();
    final id = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return DailyStamp._(id, localTime.toUtc(), civilDay(localTime));
  }

  final String id;
  final DateTime createdAt;
  final DateTime day;

  Map<String, Object> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'day': day.toIso8601String().split('T').first,
  };

  factory DailyStamp.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final String id,
      'createdAt': final String instant,
      'day': final String date,
    }) {
      final createdAt = DateTime.tryParse(instant);
      final day = DateTime.tryParse('${date}T00:00:00Z');
      if (id.isNotEmpty &&
          createdAt != null &&
          createdAt.isUtc &&
          day?.toIso8601String().split('T').first == date) {
        return DailyStamp._(id, createdAt, day!);
      }
    }
    throw const FormatException();
  }
}

abstract interface class DailyRecord {
  DailyStamp get stamp;
}

int newestDailyFirst(DailyRecord a, DailyRecord b) {
  final byTime = b.stamp.createdAt.compareTo(a.stamp.createdAt);
  return byTime == 0 ? a.stamp.id.compareTo(b.stamp.id) : byTime;
}

List<T> decodeDailyRecords<T extends DailyRecord>(
  List<dynamic> entries,
  T Function(Map<String, dynamic>) decode,
) {
  final ids = <String>{};
  final records = <T>[];
  for (final item in entries) {
    final record = decode(item as Map<String, dynamic>);
    if (!ids.add(record.stamp.id)) throw const FormatException();
    records.add(record);
  }
  return records..sort(newestDailyFirst);
}
