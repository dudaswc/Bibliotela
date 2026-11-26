import 'dart:async';
import 'dart:math';

import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'library_coordinator.dart';
import 'server_library.dart';

enum LibraryStatus { loading, loaded, error }

/// A month of the list (or the "Na fila" group) with its items.
class LibraryGroup {
  const LibraryGroup({required this.title, required this.items});

  final String title;
  final List<Item> items;
}

/// One bar of the "Por gênero" section.
class LibraryGenreShare {
  const LibraryGenreShare({
    required this.label,
    required this.count,
    required this.share,
  });

  final String label;
  final int count;

  /// 0 to 1.
  final double share;
}

/// State and actions of the library scene.
class LibraryViewModel extends ChangeNotifier {
  LibraryViewModel({
    required ServerLibrary server,
    required LibraryCoordinator coordinator,
    int? initialYear,
  }) : _server = server,
       _coordinator = coordinator,
       _year = initialYear ?? DateTime.now().year;

  /// How long the search waits after the last key before asking the server.
  static const searchDelay = Duration(milliseconds: 350);

  final ServerLibrary _server;
  final LibraryCoordinator _coordinator;

  int _year;
  String _query = '';
  ItemStatus? _statusFilter;
  ItemType? _typeFilter;
  int _searchEpoch = 0;
  int _requestId = 0;
  Timer? _searchTimer;
  LibraryStatus _status = LibraryStatus.loading;
  bool _isUpdatingList = false;
  String? _errorMessage;
  Summary? _summary;
  List<LibraryGroup> _groups = const [];
  bool _disposed = false;

  int get year => _year;

  /// The years the chip offers: the current one and the one before.
  List<int> get years {
    final top = max(DateTime.now().year, _year);
    return [top, top - 1];
  }

  LibraryStatus get status => _status;

  /// The reason of the last failure, in Portuguese.
  String? get errorMessage => _errorMessage;

  Summary? get summary => _summary;

  /// The items of [year] grouped by month of the reading date, newest first,
  /// with the ones the person only wants in the last group.
  List<LibraryGroup> get groups => _groups;

  bool get isEmpty => _groups.isEmpty;

  /// True while the list is being asked again after a filter changed.
  bool get isUpdatingList => _isUpdatingList;

  /// The text of the search field.
  String get query => _query;

  /// Changes when the search field must start empty again.
  int get searchEpoch => _searchEpoch;

  /// Null means every status.
  ItemStatus? get statusFilter => _statusFilter;

  /// Null means every type.
  ItemType? get typeFilter => _typeFilter;

  bool get hasActiveFilters =>
      _query.trim().isNotEmpty || _statusFilter != null || _typeFilter != null;

  /// The "Por gênero" bars of the year: at most five, from the largest.
  List<LibraryGenreShare> get genreShares {
    final genres = _summary?.byGenre ?? const <GenreCount>[];
    final total = genres.fold<int>(0, (sum, entry) => sum + entry.count);
    if (total == 0) return const [];
    return [
      for (final entry in genres.take(5))
        LibraryGenreShare(
          label: entry.genre ?? 'Sem gênero',
          count: entry.count,
          share: entry.count / total,
        ),
    ];
  }

  ItemFilter get _filter {
    final text = _query.trim();
    return ItemFilter(
      year: _year,
      status: _statusFilter,
      type: _typeFilter,
      query: text.isEmpty ? null : text,
      pageSize: 100,
    );
  }

  /// Loads the summary and the list of the selected year.
  Future<void> load() => _fetch(showLoading: true, withSummary: true);

  Future<void> onYearChanged(int year) {
    if (year == _year) return Future.value();
    _year = year;
    return load();
  }

  /// Called on every key. The server is only asked after a short pause.
  void onQueryChanged(String value) {
    _query = value;
    _searchTimer?.cancel();
    _searchTimer = Timer(searchDelay, _reloadList);
  }

  Future<void> onStatusChanged(ItemStatus? status) {
    if (status == _statusFilter) return Future.value();
    _statusFilter = status;
    return _reloadList();
  }

  Future<void> onTypeChanged(ItemType? type) {
    if (type == _typeFilter) return Future.value();
    _typeFilter = type;
    return _reloadList();
  }

  Future<void> onClearFilters() {
    _searchTimer?.cancel();
    _query = '';
    _statusFilter = null;
    _typeFilter = null;
    _searchEpoch++;
    return _reloadList();
  }

  /// Opens the item and, when the person comes back, reads the library again:
  /// it may have been edited or deleted there.
  Future<void> onItemTapped(Item item) async {
    await _coordinator.didSelectItem(item);
    await _refresh();
  }

  Future<void> onNewItemTapped() async {
    await _coordinator.didTapNewItem();
    await _refresh();
  }

  void onProfileTabTapped() => _coordinator.didSelectProfileTab();

  void onThemeTapped() => _coordinator.didToggleTheme();

  Future<void> onLogoutTapped() async {
    await _server.logout();
    _coordinator.didLogout();
  }

  /// Reads everything again without the loading screen.
  Future<void> _refresh() => _fetch(showLoading: false, withSummary: true);

  /// Reads only the list, after a filter changed.
  Future<void> _reloadList() => _fetch(showLoading: false, withSummary: false);

  Future<void> _fetch({
    required bool showLoading,
    required bool withSummary,
  }) async {
    if (_disposed) return;
    final requestId = ++_requestId;
    if (showLoading) {
      _status = LibraryStatus.loading;
      _errorMessage = null;
    } else {
      _isUpdatingList = true;
    }
    _notify();

    final summaryFuture = withSummary ? _server.fetchSummary(_year) : null;
    final itemsFuture = _server.fetchItems(_filter);
    final summary = summaryFuture == null ? null : await summaryFuture;
    final items = await itemsFuture;

    // The person changed something while this was loading: ignore the answer.
    if (requestId != _requestId) return;

    _isUpdatingList = false;
    final error = summary?.errorOrNull ?? items.errorOrNull;
    if (error != null) {
      _status = LibraryStatus.error;
      _errorMessage = error.message;
    } else {
      if (summary != null) _summary = summary.valueOrNull;
      _groups = _group(items.valueOrNull?.items ?? const []);
      _status = LibraryStatus.loaded;
      _errorMessage = null;
    }
    _notify();
  }

  static List<LibraryGroup> _group(List<Item> items) {
    final byMonth = groupBy(items, (Item item) => item.readingDate?.monthKey);
    return [
      for (final entry in byMonth.entries)
        LibraryGroup(
          title: entry.key == null
              ? 'Na fila'
              : formatMonthHeading(entry.value.first.readingDate!),
          items: entry.value,
        ),
    ];
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _searchTimer?.cancel();
    super.dispose();
  }
}
