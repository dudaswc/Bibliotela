import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:flutter/material.dart';

import '../app_dependencies.dart';
import '../scenes/item_detail/item_detail_factory.dart';
import '../scenes/item_form/item_form_factory.dart';
import '../scenes/library/library_factory.dart';
import '../scenes/login/login_factory.dart';
import '../scenes/profile/profile_factory.dart';
import 'app_navigation.dart';

/// Builds the screens and moves between them.
class AppRouter implements AppNavigation {
  AppRouter(this.dependencies);

  final AppDependencies dependencies;
  final navigatorKey = GlobalKey<NavigatorState>();

  /// The theme the app is showing. The app listens to it.
  final themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

  Widget login() => LoginFactory.make(dependencies, navigation: this);

  Widget library() => LibraryFactory.make(dependencies, navigation: this);

  Widget profile() => ProfileFactory.make(dependencies, navigation: this);

  @override
  void showLibrary() => _replaceAll(library(), animated: false);

  @override
  void showProfile() => _replaceAll(profile(), animated: false);

  @override
  void showLogin() => _replaceAll(login());

  @override
  Future<void> showItemDetail(String itemId) async {
    await navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailFactory.make(
          dependencies,
          navigation: this,
          itemId: itemId,
        ),
      ),
    );
  }

  @override
  Future<void> showItemForm({Item? item}) async {
    await navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => ItemFormFactory.make(
          dependencies,
          navigation: this,
          item: item,
        ),
      ),
    );
  }

  @override
  void goBack() => navigatorKey.currentState?.pop();

  @override
  void toggleTheme() {
    themeMode.value = themeMode.value == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
  }

  /// Puts [screen] as the only screen. The tabs do not animate.
  void _replaceAll(Widget screen, {bool animated = true}) {
    final route = animated
        ? MaterialPageRoute<void>(builder: (_) => screen)
        : PageRouteBuilder<void>(
            pageBuilder: (context, animation, secondaryAnimation) => screen,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          );
    navigatorKey.currentState?.pushAndRemoveUntil(route, (_) => false);
  }
}
