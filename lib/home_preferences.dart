import 'protected_journal_file.dart';

/// Names are persisted identifiers; do not rename them without a migration.
enum HomeModule {
  emotions('Эмоции'),
  care('Забота о себе'),
  help('Помощь в моменте'),
  plan('Личный план'),
  journal('Личный дневник'),
  continuation('Продолжение записей и практик'),
  catalog('Каталог и избранное');

  const HomeModule(this.label);
  final String label;
}

enum HomeInterest {
  reflection('Самопознание', [HomeModule.emotions, HomeModule.journal, HomeModule.catalog]),
  wellbeing('Эмоциональное благополучие', [HomeModule.emotions, HomeModule.care, HomeModule.help]),
  stress('Стресс и тревога', [HomeModule.help, HomeModule.plan, HomeModule.catalog]),
  journaling('Личный дневник', [HomeModule.journal, HomeModule.emotions]),
  relationships('Отношения и общение', [HomeModule.help, HomeModule.catalog, HomeModule.journal]),
  goals('Цели и развитие', [HomeModule.plan, HomeModule.catalog, HomeModule.journal]),
  recovery('Отдых и восстановление', [HomeModule.care, HomeModule.emotions, HomeModule.plan]),
  specialist('Работа со специалистом', [HomeModule.journal, HomeModule.plan, HomeModule.catalog]);

  const HomeInterest(this.label, this.modules);
  final String label;
  final List<HomeModule> modules;
}

class HomePreferences {
  HomePreferences({
    this.configured = false,
    Iterable<HomeModule> order = HomeModule.values,
    Iterable<HomeModule> hidden = const [HomeModule.catalog],
    Iterable<HomeInterest> interests = const [],
    Iterable<String> favorites = const [],
  }) : order = List.unmodifiable({...order, ...HomeModule.values}),
       hidden = Set.unmodifiable(hidden),
       interests = Set.unmodifiable(interests),
       favorites = Set.unmodifiable(favorites);

  final bool configured;
  final List<HomeModule> order;
  final Set<HomeModule> hidden;
  final Set<HomeInterest> interests;
  final Set<String> favorites;

  List<HomeModule> get visible =>
      order.where((module) => !hidden.contains(module)).toList();

  HomePreferences copyWith({
    bool? configured,
    Iterable<HomeModule>? order,
    Iterable<HomeModule>? hidden,
    Iterable<HomeInterest>? interests,
    Iterable<String>? favorites,
  }) => HomePreferences(
    configured: configured ?? this.configured,
    order: order ?? this.order,
    hidden: hidden ?? this.hidden,
    interests: interests ?? this.interests,
    favorites: favorites ?? this.favorites,
  );

  HomePreferences suggest(Iterable<HomeInterest> selection) {
    final chosen = selection.toSet();
    if (chosen.isEmpty) {
      return copyWith(interests: chosen, order: HomeModule.values,
          hidden: const [HomeModule.catalog]);
    }
    final suggested = <HomeModule>{
      for (final interest in HomeInterest.values)
        if (chosen.contains(interest)) ...interest.modules,
      HomeModule.continuation,
    };
    return copyWith(
      interests: chosen,
      order: [...suggested, ...HomeModule.values],
      hidden: HomeModule.values.where((module) => !suggested.contains(module)),
    );
  }

  Map<String, Object> toJson() => {
    'configured': configured,
    'order': order.map((item) => item.name).toList(),
    'hidden': hidden.map((item) => item.name).toList(),
    'interests': interests.map((item) => item.name).toList(),
    'favorites': favorites.toList(),
  };

  factory HomePreferences.fromJson(Map<String, dynamic> json) => HomePreferences(
    configured: json['configured'] as bool,
    order: (json['order'] as List).cast<String>().map(HomeModule.values.byName),
    hidden: (json['hidden'] as List).cast<String>().map(HomeModule.values.byName),
    interests: (json['interests'] as List).cast<String>().map(HomeInterest.values.byName),
    favorites: (json['favorites'] as List).cast<String>(),
  );
}

class HomePreferencesStore {
  const HomePreferencesStore();

  static final _file = ProtectedJournalFile<HomePreferences>(
    'preferences',
    empty: HomePreferences.new,
    decode: HomePreferences.fromJson,
    encode: (value) => value.toJson(),
  );

  Future<HomePreferences> read() => _file.read();

  Future<void> saveLayout(HomePreferences layout) => _file.update(
    (current) => current.copyWith(
      configured: true,
      order: layout.order,
      hidden: layout.hidden,
      interests: layout.interests,
    ),
  );

  Future<void> setFavorite(String id, bool enabled) => _file.update(
    (current) => current.copyWith(
      favorites: enabled
          ? {...current.favorites, id}
          : current.favorites.where((item) => item != id),
    ),
  );
}
