import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:bibliotela/scenes/library/library_coordinator.dart';
import 'package:bibliotela/scenes/library/library_view.dart';
import 'package:bibliotela/scenes/library/library_view_model.dart';
import 'package:bibliotela/scenes/library/server_library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

class _Coordinator implements LibraryCoordinator {
  int logouts = 0;
  int newItems = 0;
  int profileTabs = 0;
  int themeToggles = 0;
  final selected = <Item>[];

  @override
  void didLogout() => logouts++;

  @override
  Future<void> didSelectItem(Item item) async => selected.add(item);

  @override
  Future<void> didTapNewItem() async => newItems++;

  @override
  void didSelectProfileTab() => profileTabs++;

  @override
  void didToggleTheme() => themeToggles++;
}

void main() {
  late _Coordinator coordinator;

  Future<void> open(WidgetTester tester) async {
    coordinator = _Coordinator();
    final viewModel = LibraryViewModel(
      server: DefaultServerLibrary(),
      coordinator: coordinator,
      initialYear: 2026,
    );
    await pumpScreen(tester, LibraryView(viewModel: viewModel));
    await tester.pumpAndSettle();
  }

  /// The summary, the genres and the filters come before the list.
  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.dragUntilVisible(
        finder,
        find.byKey(const Key('library_list')),
        const Offset(0, -300),
      );

  testWidgets('loads and shows the first month with its items', (tester) async {
    await open(tester);
    expect(find.text('Bibliotela'), findsOneWidget);
    await scrollTo(tester, find.text('Titanic'));
    expect(textIgnoringCase('Outubro de 2026'), findsOneWidget);
    expect(find.text('Titanic'), findsOneWidget);
    expect(find.text('Drácula'), findsOneWidget);
  });

  testWidgets('shows the subtitle of an item', (tester) async {
    await open(tester);
    await scrollTo(tester, find.text('Terror · Bram Stoker'));
    expect(find.text('Terror · Bram Stoker'), findsOneWidget);
  });

  testWidgets('shows the search, the status and the type filters', (tester) async {
    await open(tester);
    await scrollTo(tester, find.text('Buscar por título ou autor'));
    expect(find.text('Buscar por título ou autor'), findsOneWidget);
    expect(find.text('Concluídos'), findsOneWidget);
    expect(find.text('Filmes'), findsOneWidget);
  });

  testWidgets('tapping an item tells the coordinator', (tester) async {
    await open(tester);
    await scrollTo(tester, find.text('Titanic'));
    await tester.tap(find.text('Titanic'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(coordinator.selected.single.title, 'Titanic');
  });

  testWidgets('the new item button tells the coordinator', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('library_new_item')));
    await tester.pumpAndSettle();
    expect(coordinator.newItems, 1);
  });

  testWidgets('the Profile tab tells the coordinator', (tester) async {
    await open(tester);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(coordinator.profileTabs, 1);
  });

  testWidgets('the theme button tells the coordinator', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('library_theme')));
    await tester.pumpAndSettle();
    expect(coordinator.themeToggles, 1);
  });

  testWidgets('scrolling down reaches the "Na fila" group', (tester) async {
    await open(tester);
    await tester.dragUntilVisible(
      textIgnoringCase('Na fila'),
      find.byKey(const Key('library_list')),
      const Offset(0, -300),
    );
    expect(textIgnoringCase('Na fila'), findsOneWidget);
  });

  testWidgets('the logout button ends the session', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('library_logout')));
    await tester.pumpAndSettle();
    expect(coordinator.logouts, 1);
  });
}
