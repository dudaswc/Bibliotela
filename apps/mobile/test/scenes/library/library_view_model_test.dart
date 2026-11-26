import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:bibliotela/scenes/library/library_coordinator.dart';
import 'package:bibliotela/scenes/library/library_view_model.dart';
import 'package:bibliotela/scenes/library/server_library.dart';
import 'package:flutter_test/flutter_test.dart';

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

/// Wraps the offline server and can be told to fail.
class _Server implements ServerLibrary {
  final _inner = DefaultServerLibrary();
  AppError? failure;
  int logouts = 0;

  @override
  Future<Result<Summary>> fetchSummary(int year) async =>
      failure != null ? Failure(failure!) : _inner.fetchSummary(year);

  @override
  Future<Result<Page<Item>>> fetchItems(ItemFilter filter) async =>
      failure != null ? Failure(failure!) : _inner.fetchItems(filter);

  @override
  Future<void> logout() async => logouts++;
}

void main() {
  late _Server server;
  late _Coordinator coordinator;
  late LibraryViewModel viewModel;

  setUp(() {
    server = _Server();
    coordinator = _Coordinator();
    viewModel = LibraryViewModel(server: server, coordinator: coordinator, initialYear: 2026);
  });
  tearDown(() => viewModel.dispose());

  int countItems() => viewModel.groups.fold(0, (sum, group) => sum + group.items.length);

  test('starts loading', () {
    expect(viewModel.status, LibraryStatus.loading);
    expect(viewModel.summary, isNull);
  });

  test('load reads the summary and the list of the year', () async {
    await viewModel.load();
    expect(viewModel.status, LibraryStatus.loaded);
    expect(viewModel.summary?.books, const BooksSummary(finished: 9, pages: 3024));
    expect(viewModel.summary?.averageRating, 8.5);
    expect(countItems(), 31); // 25 of 2026 + the 6 wanted ones
  });

  test('groups by month, newest first, with "Na fila" at the end', () async {
    await viewModel.load();
    final titles = viewModel.groups.map((g) => g.title).toList();
    expect(titles.first, 'Outubro de 2026');
    expect(titles.last, 'Na fila');
    expect(titles, contains('Setembro de 2026'));
    expect(viewModel.groups.last.items.length, 6);
    expect(viewModel.groups.first.items.first.title, 'Titanic');
  });

  test('changing the year reloads both the summary and the list', () async {
    await viewModel.load();
    await viewModel.onYearChanged(2025);
    expect(viewModel.year, 2025);
    expect(viewModel.summary?.books.finished, 6);
    expect(viewModel.groups.first.title, 'Dezembro de 2025');
    expect(countItems(), 20); // 14 of 2025 + the 6 wanted ones
  });

  test('choosing the same year does not reload', () async {
    await viewModel.load();
    var notifications = 0;
    viewModel.addListener(() => notifications++);
    await viewModel.onYearChanged(2026);
    expect(notifications, 0);
  });

  test('a failure becomes the error state with the message', () async {
    server.failure = const NetworkError();
    await viewModel.load();
    expect(viewModel.status, LibraryStatus.error);
    expect(viewModel.errorMessage, const NetworkError().message);
  });

  test('loading again after a failure recovers', () async {
    server.failure = const NetworkError();
    await viewModel.load();
    server.failure = null;
    await viewModel.load();
    expect(viewModel.status, LibraryStatus.loaded);
    expect(viewModel.errorMessage, isNull);
  });

  test('a year with nothing but the wanted items still lists them', () async {
    await viewModel.onYearChanged(1999);
    expect(viewModel.status, LibraryStatus.loaded);
    expect(viewModel.summary?.books.finished, 0);
    expect(viewModel.groups.single.title, 'Na fila');
  });

  test('the year chip offers the current year and the one before', () {
    expect(viewModel.years.length, 2);
    expect(viewModel.years.first - viewModel.years.last, 1);
    expect(viewModel.years.first, greaterThanOrEqualTo(2026));
  });

  test('logout ends the session and tells the coordinator', () async {
    await viewModel.onLogoutTapped();
    expect(server.logouts, 1);
    expect(coordinator.logouts, 1);
  });

  Iterable<Item> allItems() => viewModel.groups.expand((group) => group.items);

  test('filtering by type keeps only that type', () async {
    await viewModel.load();
    await viewModel.onTypeChanged(ItemType.book);
    expect(viewModel.typeFilter, ItemType.book);
    expect(viewModel.hasActiveFilters, isTrue);
    expect(allItems(), isNotEmpty);
    expect(allItems().every((item) => item.type == ItemType.book), isTrue);
  });

  test('filtering by status keeps only that status', () async {
    await viewModel.load();
    await viewModel.onStatusChanged(ItemStatus.done);
    expect(allItems(), isNotEmpty);
    expect(allItems().every((item) => item.status == ItemStatus.done), isTrue);
  });

  test('the search waits for a pause and then finds by title', () async {
    await viewModel.load();
    viewModel.onQueryChanged('duna');
    await Future<void>.delayed(
      LibraryViewModel.searchDelay + const Duration(milliseconds: 200),
    );
    expect(allItems().map((item) => item.title), contains('Duna'));
    expect(allItems().every((item) => item.title.toLowerCase().contains('duna')), isTrue);
  });

  test('clearing the filters brings every item back', () async {
    await viewModel.load();
    final total = countItems();
    await viewModel.onTypeChanged(ItemType.movie);
    expect(countItems(), lessThan(total));
    final epoch = viewModel.searchEpoch;
    await viewModel.onClearFilters();
    expect(viewModel.hasActiveFilters, isFalse);
    expect(viewModel.searchEpoch, epoch + 1);
    expect(countItems(), total);
  });

  test('the genre bars come from the summary, at most five', () async {
    await viewModel.load();
    final bars = viewModel.genreShares;
    expect(bars, isNotEmpty);
    expect(bars.length, lessThanOrEqualTo(5));
    expect(bars.every((bar) => bar.share > 0 && bar.share <= 1), isTrue);
  });

  test('opening an item tells the coordinator and reads the library again', () async {
    await viewModel.load();
    final item = allItems().first;
    await viewModel.onItemTapped(item);
    expect(coordinator.selected.single, item);
    expect(viewModel.status, LibraryStatus.loaded);
  });

  test('the new item, profile and theme buttons tell the coordinator', () async {
    await viewModel.load();
    await viewModel.onNewItemTapped();
    viewModel.onProfileTabTapped();
    viewModel.onThemeTapped();
    expect(coordinator.newItems, 1);
    expect(coordinator.profileTabs, 1);
    expect(coordinator.themeToggles, 1);
  });
}
