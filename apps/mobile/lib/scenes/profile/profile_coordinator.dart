import '../../navigation/app_navigation.dart';

/// Navigation out of the profile scene.
abstract interface class ProfileCoordinator {
  /// The person signed out.
  void didLogout();

  /// The person tapped the Library tab.
  void didSelectLibraryTab();
}

class DefaultProfileCoordinator implements ProfileCoordinator {
  const DefaultProfileCoordinator({required AppNavigation navigation})
    : _navigation = navigation;

  final AppNavigation _navigation;

  @override
  void didLogout() => _navigation.showLogin();

  @override
  void didSelectLibraryTab() => _navigation.showLibrary();
}
