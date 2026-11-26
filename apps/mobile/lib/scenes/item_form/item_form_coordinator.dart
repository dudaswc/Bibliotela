import '../../navigation/app_navigation.dart';

/// Navigation out of the item form scene.
abstract interface class ItemFormCoordinator {
  /// The item was saved.
  void didSave();

  /// The person gave up.
  void didCancel();
}

class DefaultItemFormCoordinator implements ItemFormCoordinator {
  const DefaultItemFormCoordinator({required AppNavigation navigation})
    : _navigation = navigation;

  final AppNavigation _navigation;

  @override
  void didSave() => _navigation.goBack();

  @override
  void didCancel() => _navigation.goBack();
}
