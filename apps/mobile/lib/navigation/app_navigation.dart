import 'package:bibliotela_core/bibliotela_core.dart';

/// Where the coordinators can send the person. The scenes only know this
/// interface; [AppRouter] is the one that builds the screens.
abstract interface class AppNavigation {
  /// Signed in (or the Library tab): goes to the library and forgets the
  /// screens below it.
  void showLibrary();

  /// The Profile tab.
  void showProfile();

  /// Signed out: goes to the login and forgets everything else.
  void showLogin();

  /// Opens the detail of the item with [itemId]. Completes when the person
  /// comes back, so the caller can reload what may have changed.
  Future<void> showItemDetail(String itemId);

  /// Opens the form: a new item, or the edition of [item]. Completes when the
  /// form is closed.
  Future<void> showItemForm({Item? item});

  /// Closes the current screen.
  void goBack();

  /// Switches between the light and the dark theme.
  void toggleTheme();
}
