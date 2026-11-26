import 'package:bibliotela_core/bibliotela_core.dart';

/// Backend used by the item form scene.
abstract interface class ServerItemForm {
  /// The genres the person can choose from.
  Future<Result<List<String>>> fetchGenres();

  Future<Result<Item>> createItem(Item item);

  Future<Result<Item>> updateItem(Item item);
}

/// Offline [ServerItemForm] for development and previews.
class DefaultServerItemForm implements ServerItemForm {
  DefaultServerItemForm({ItemRepository? items, GenreRepository? genres})
    : _items = items ?? InMemoryItemRepository(),
      _genres = genres ?? const InMemoryGenreRepository();

  final ItemRepository _items;
  final GenreRepository _genres;

  @override
  Future<Result<List<String>>> fetchGenres() => _genres.list();

  @override
  Future<Result<Item>> createItem(Item item) => _items.create(item);

  @override
  Future<Result<Item>> updateItem(Item item) => _items.update(item);
}

/// Real [ServerItemForm], talking to the Bibliotela API.
class ServerItemFormImpl implements ServerItemForm {
  const ServerItemFormImpl({
    required ItemRepository items,
    required GenreRepository genres,
  }) : _items = items,
       _genres = genres;

  final ItemRepository _items;
  final GenreRepository _genres;

  @override
  Future<Result<List<String>>> fetchGenres() => _genres.list();

  @override
  Future<Result<Item>> createItem(Item item) => _items.create(item);

  @override
  Future<Result<Item>> updateItem(Item item) => _items.update(item);
}
