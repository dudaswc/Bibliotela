import 'package:bibliotela_core/bibliotela_core.dart';

import '../../navigation/app_navigation.dart';

/// Navigation out of the library scene.
abstract interface class LibraryCoordinator {
  /// The person signed out.
  void didLogout();

  /// The person opened [item]. Completes when they come back.
  Future<void> didSelectItem(Item item);

  /// The person wants to add an item. Completes when they come back.
  Future<void> didTapNewItem();

  /// The person tapped the Profile tab.
  void didSelectProfileTab();

  /// The person asked for the other theme.
  void didToggleTheme();
}

class DefaultLibraryCoordinator implements LibraryCoordinator {
  const DefaultLibraryCoordinator({required AppNavigation navigation})
    : _navigation = navigation;

  final AppNavigation _navigation;

  @override
  void didLogout() => _navigation.showLogin();

  @override
  Future<void> didSelectItem(Item item) => _navigation.showItemDetail(item.id);

  @override
  Future<void> didTapNewItem() => _navigation.showItemForm();

  @override
  void didSelectProfileTab() => _navigation.showProfile();

  @override
  void didToggleTheme() => _navigation.toggleTheme();
}
