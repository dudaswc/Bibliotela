import 'package:bibliotela_core/bibliotela_core.dart';

import '../../navigation/app_navigation.dart';

/// Navigation out of the item detail scene.
abstract interface class ItemDetailCoordinator {
  /// The person went back.
  void didGoBack();

  /// The person wants to edit [item]. Completes when they come back.
  Future<void> didTapEdit(Item item);

  /// The item was deleted: there is nothing left to show.
  void didDelete();
}

class DefaultItemDetailCoordinator implements ItemDetailCoordinator {
  const DefaultItemDetailCoordinator({required AppNavigation navigation})
    : _navigation = navigation;

  final AppNavigation _navigation;

  @override
  void didGoBack() => _navigation.goBack();

  @override
  Future<void> didTapEdit(Item item) => _navigation.showItemForm(item: item);

  @override
  void didDelete() => _navigation.goBack();
}
