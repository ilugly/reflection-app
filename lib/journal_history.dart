import 'daily_record.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'emotion_record.dart';
import 'emotion_store.dart';
import 'screeners.dart';
import 'self_care_record.dart';
import 'self_care_store.dart';

enum JournalType {
  all('all', 'Все типы'),
  thought('thought', 'Мысли'),
  emotion('emotion', 'Эмоции'),
  care('self_care', 'Забота о себе'),
  practice('practice', 'Практики'),
  screening('screening', 'Опросники');

  const JournalType(this.id, this.label);
  final String id;
  final String label;
}

enum JournalPeriod {
  all('За всё время'),
  today('За сегодня', days: 1),
  week('За 7 дней', days: 7),
  month('За 30 дней', days: 30);

  const JournalPeriod(this.label, {this.days});
  final String label;
  final int? days;

  bool includes(DateTime recordedDay, DateTime localNow) {
    final length = days;
    if (length == null) return true;
    final today = civilDay(localNow);
    final firstDay = today.subtract(Duration(days: length - 1));
    return !recordedDay.isBefore(firstDay) && !recordedDay.isAfter(today);
  }
}

sealed class JournalEntry {
  const JournalEntry();

  String get id;
  DateTime get createdAt;
  DateTime get day;
  JournalType get type;
  String get title;
}

final class DraftJournalEntry extends JournalEntry {
  const DraftJournalEntry(this.entry);

  final Draft entry;

  @override
  String get id => entry.id;
  @override
  DateTime get createdAt => entry.createdAt;
  @override
  DateTime get day => civilDay(createdAt.toLocal());
  @override
  JournalType get type => entry.activityId == null
      ? JournalType.thought
      : Screener.byId(entry.activityId) == null
      ? JournalType.practice
      : JournalType.screening;
  @override
  String get title => entry.situation;
}

final class EmotionJournalEntry extends JournalEntry {
  const EmotionJournalEntry(this.entry);

  final EmotionRecord entry;

  @override
  String get id => entry.stamp.id;
  @override
  DateTime get createdAt => entry.stamp.createdAt;
  @override
  DateTime get day => entry.stamp.day;
  @override
  JournalType get type => JournalType.emotion;
  @override
  String get title => entry.title;
}

final class CareJournalEntry extends JournalEntry {
  const CareJournalEntry(this.entry, this.title);

  final CareRecord entry;
  @override
  final String title;

  @override
  String get id => entry.stamp.id;
  @override
  DateTime get createdAt => entry.stamp.createdAt;
  @override
  DateTime get day => entry.stamp.day;
  @override
  JournalType get type => JournalType.care;
}

class JournalSnapshot {
  const JournalSnapshot({
    required this.entries,
    required this.hasReadError,
    required this.hasReadableSource,
  });

  final List<JournalEntry> entries;
  final bool hasReadError;
  final bool hasReadableSource;

  Iterable<JournalEntry> filter(
    JournalType type,
    JournalPeriod period,
    DateTime now,
  ) => entries.where(
    (entry) =>
        (type == JournalType.all || entry.type == type) &&
        period.includes(entry.day, now),
  );
}

class JournalHistory {
  const JournalHistory({required this.drafts, this.emotions, this.care});

  final DraftStore drafts;
  final EmotionStore? emotions;
  final CareStore? care;

  Future<JournalSnapshot> read() async {
    final sources = await Future.wait([
      _part(() async => (await drafts.list()).map(DraftJournalEntry.new)),
      if (emotions case final store?)
        _part(() async => (await store.list()).map(EmotionJournalEntry.new)),
      if (care case final store?)
        _part(() async {
          final journal = await store.read();
          return journal.entries.map(
            (entry) =>
                CareJournalEntry(entry, journal.labelFor(entry.categoryId)),
          );
        }),
    ]);
    final entries = sources.expand((source) => source.entries).toList()
      ..sort((a, b) {
        final byTime = b.createdAt.compareTo(a.createdAt);
        if (byTime != 0) return byTime;
        final byType = a.type.id.compareTo(b.type.id);
        return byType == 0 ? a.id.compareTo(b.id) : byType;
      });
    return JournalSnapshot(
      entries: List.unmodifiable(entries),
      hasReadError: sources.any((source) => source.failed),
      hasReadableSource: sources.any((source) => !source.failed),
    );
  }

  Future<({List<JournalEntry> entries, bool failed})> _part(
    Future<Iterable<JournalEntry>> Function() load,
  ) async {
    try {
      return (entries: (await load()).toList(), failed: false);
    } catch (_) {
      return (entries: const <JournalEntry>[], failed: true);
    }
  }
}
