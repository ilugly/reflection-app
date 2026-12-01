import 'daily_record.dart';
import 'emotion_record.dart';
import 'protected_journal_file.dart';

abstract interface class EmotionStore {
  Future<List<EmotionRecord>> list();
  Future<void> save(EmotionRecord entry);
  Future<void> remove(String id);
}

class SecureEmotionStore implements EmotionStore {
  const SecureEmotionStore();

  static final _file = ProtectedJournalFile<List<EmotionRecord>>(
    'emotions',
    empty: () => const [],
    decode: (json) =>
        decodeDailyRecords(json['entries'] as List, EmotionRecord.fromJson),
    encode: (entries) => {
      'entries': entries.map((entry) => entry.toJson()).toList(),
    },
  );

  @override
  Future<List<EmotionRecord>> list() => _file.read();

  @override
  Future<void> save(EmotionRecord entry) => _file.update(
    (entries) => [
      ...entries.where((item) => item.stamp.id != entry.stamp.id),
      entry,
    ],
  );

  @override
  Future<void> remove(String id) => _file.update((entries) {
    final remaining = entries.where((entry) => entry.stamp.id != id).toList();
    return remaining.length == entries.length ? entries : remaining;
  });
}
