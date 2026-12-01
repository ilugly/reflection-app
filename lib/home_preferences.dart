import 'protected_journal_file.dart';

class HomePreferences {
  HomePreferences()
    : this.fromJson(const {
        'configured': false,
        'order': [
          'emotions',
          'care',
          'help',
          'plan',
          'journal',
          'continuation',
          'catalog',
        ],
        'hidden': ['catalog'],
        'interests': <String>[],
        'favorites': <String>[],
      });

  // Preserve the previous layout keys and any other settings when writing.
  HomePreferences.fromJson(Map<String, Object?> data)
    : _data = data,
      onboardingCompleted = (data['onboardingCompleted'] as bool?) ?? false,
      recommendedToolId = data['recommendedToolId'] as String?,
      favorites = Set.unmodifiable((data['favorites'] as List).cast<String>());

  final Map<String, Object?> _data;
  final bool onboardingCompleted;
  final String? recommendedToolId;
  final Set<String> favorites;

  HomePreferences withOnboarding(String? toolId) => HomePreferences.fromJson({
    ..._data,
    'onboardingCompleted': true,
    'recommendedToolId': toolId,
  });

  HomePreferences withFavorite(String id, bool enabled) =>
      HomePreferences.fromJson({
        ..._data,
        'favorites': enabled
            ? {...favorites, id}.toList()
            : favorites.where((item) => item != id).toList(),
      });
}

class HomePreferencesStore {
  const HomePreferencesStore();

  static final _file = ProtectedJournalFile<HomePreferences>(
    'preferences',
    empty: HomePreferences.new,
    decode: HomePreferences.fromJson,
    encode: (value) => value._data,
  );

  Future<HomePreferences> read() => _file.read();

  Future<void> completeOnboarding(String? toolId) =>
      _file.update((current) => current.withOnboarding(toolId));

  Future<void> setFavorite(String id, bool enabled) =>
      _file.update((current) => current.withFavorite(id, enabled));
}
