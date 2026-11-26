import 'package:bibliotela_core/bibliotela_core.dart';

/// Data the item detail scene reads and changes in the backend.
abstract interface class ServerItemDetail {
  Future<Result<Item>> fetchItem(String id);

  Future<Result<void>> deleteItem(String id);
}

/// Offline [ServerItemDetail] for development and previews: the sample items.
class DefaultServerItemDetail implements ServerItemDetail {
  DefaultServerItemDetail({ItemRepository? items})
    : _items = items ?? InMemoryItemRepository();

  final ItemRepository _items;

  @override
  Future<Result<Item>> fetchItem(String id) => _items.getById(id);

  @override
  Future<Result<void>> deleteItem(String id) => _items.delete(id);
}

/// Real [ServerItemDetail], talking to the Bibliotela API.
class ServerItemDetailImpl implements ServerItemDetail {
  const ServerItemDetailImpl({required ItemRepository items})
    : _items = items;

  final ItemRepository _items;

  @override
  Future<Result<Item>> fetchItem(String id) => _items.getById(id);

  @override
  Future<Result<void>> deleteItem(String id) => _items.delete(id);
}
