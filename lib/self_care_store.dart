import 'daily_record.dart';
import 'protected_journal_file.dart';
import 'self_care_record.dart';

abstract interface class CareStore {
  Future<CareJournal> read();
  Future<void> save(CareRecord entry, {String? newCategory});
  Future<void> remove(String id);
  Future<void> setDailyGoal(int? goal);
}

class SecureCareStore implements CareStore {
  const SecureCareStore();

  static final _file = ProtectedJournalFile<CareJournal>(
    'self_care',
    empty: CareJournal.new,
    decode: CareJournal.fromJson,
    encode: (journal) => journal.toJson(),
  );

  @override
  Future<CareJournal> read() => _file.read();

  @override
  Future<void> save(CareRecord entry, {String? newCategory}) =>
      _file.update((journal) {
        final categories = [...journal.customCategories];
        var saved = entry;
        if (newCategory case final name? when name.trim().isNotEmpty) {
          final label = name.trim();
          final existing = categories
              .where(
                (category) =>
                    category.label.toLowerCase() == label.toLowerCase(),
              )
              .firstOrNull;
          final category =
              existing ??
              CareCategory(
                id: 'custom.${DailyStamp.start(DateTime.now()).id}',
                label: label,
              );
          if (existing == null) categories.add(category);
          saved = entry.withCategory(category.id);
        }
        return CareJournal(
          entries: [
            ...journal.entries.where((item) => item.stamp.id != entry.stamp.id),
            saved,
          ],
          customCategories: categories,
          dailyGoal: journal.dailyGoal,
        );
      });

  @override
  Future<void> remove(String id) => _file.update((journal) {
    final remaining = journal.entries
        .where((entry) => entry.stamp.id != id)
        .toList();
    return remaining.length == journal.entries.length
        ? journal
        : CareJournal(
            entries: remaining,
            customCategories: journal.customCategories,
            dailyGoal: journal.dailyGoal,
          );
  });

  @override
  Future<void> setDailyGoal(int? goal) => _file.update(
    (journal) => goal == journal.dailyGoal
        ? journal
        : CareJournal(
            entries: journal.entries,
            customCategories: journal.customCategories,
            dailyGoal: goal,
          ),
  );
}
