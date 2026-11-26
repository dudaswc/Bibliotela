import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'item_form_coordinator.dart';
import 'server_item_form.dart';

/// State and actions of the form that creates or edits an item.
class ItemFormViewModel extends ChangeNotifier {
  /// Pass [item] to edit it; leave it out to create a new one.
  ItemFormViewModel({
    required ServerItemForm server,
    required ItemFormCoordinator coordinator,
    Item? item,
  }) : _server = server,
       _coordinator = coordinator,
       _original = item,
       _type = item?.type ?? ItemType.book,
       _status = item?.status ?? ItemStatus.want,
       _title = item?.title ?? '',
       _genre = item?.genre,
       _author = item?.author ?? '',
       _specific = _specificOf(item),
       _startedAt = item?.startedAt,
       _finishedAt = item?.finishedAt,
       _rating = item?.rating,
       _note = item?.note ?? '';

  final ServerItemForm _server;
  final ItemFormCoordinator _coordinator;
  final Item? _original;

  ItemType _type;
  ItemStatus _status;
  String _title;
  String? _genre;
  String _author;
  String _specific;
  LocalDate? _startedAt;
  LocalDate? _finishedAt;
  int? _rating;
  String _note;
  List<String> _genres = const [];

  String? _titleError;
  String? _startedAtError;
  String? _finishedAtError;
  String? _specificError;
  String? _errorMessage;
  bool _isSaving = false;
  bool _disposed = false;

  bool get isEditing => _original != null;

  ItemType get type => _type;
  ItemStatus get status => _status;
  String get title => _title;
  String? get genre => _genre;
  String get author => _author;

  /// Pages, seasons or minutes, as typed.
  String get specific => _specific;
  LocalDate? get startedAt => _startedAt;
  LocalDate? get finishedAt => _finishedAt;
  int? get rating => _rating;
  String get note => _note;

  String? get titleError => _titleError;
  String? get startedAtError => _startedAtError;
  String? get finishedAtError => _finishedAtError;
  String? get specificError => _specificError;

  /// A failure that is not about one field (no network, rejected by the
  /// server).
  String? get errorMessage => _errorMessage;
  bool get isSaving => _isSaving;

  /// The start date applies once the person has started.
  bool get showStartedAt => _status != ItemStatus.want;

  /// The end date and the rating only apply to what is done.
  bool get showFinishedAt => _status == ItemStatus.done;
  bool get showRating => _status == ItemStatus.done;

  bool get showAuthor => _type == ItemType.book;

  /// What the number field is about, by type.
  String get specificLabel => switch (_type) {
    ItemType.book => 'Páginas',
    ItemType.series => 'Temporadas',
    ItemType.movie => 'Duração em minutos',
  };

  /// The genres of the list, plus the item's own when it is not there.
  List<String> get genreOptions {
    final current = _genre;
    return [
      ..._genres,
      if (current != null && !_genres.contains(current)) current,
    ];
  }

  /// Reads the genres the person can choose from. If it fails the list stays
  /// short and the form still works.
  Future<void> loadGenres() async {
    final result = await _server.fetchGenres();
    final genres = result.valueOrNull;
    if (genres == null) return;
    _genres = genres;
    _notify();
  }

  void onTypeChanged(ItemType type) {
    if (type == _type) return;
    _type = type;
    // Pages, seasons and minutes are different things: start again.
    _specific = '';
    _specificError = null;
    _notify();
  }

  void onStatusChanged(ItemStatus status) {
    if (status == _status) return;
    _status = status;
    if (status != ItemStatus.done) {
      _rating = null;
      _finishedAt = null;
      _finishedAtError = null;
    }
    if (status == ItemStatus.want) {
      _startedAt = null;
      _startedAtError = null;
    }
    _notify();
  }

  void onTitleChanged(String value) {
    _title = value;
    _titleError = null;
    _errorMessage = null;
    _notify();
  }

  void onGenreChanged(String? value) {
    _genre = value;
    _notify();
  }

  void onAuthorChanged(String value) {
    _author = value;
    _notify();
  }

  void onSpecificChanged(String value) {
    _specific = value;
    _specificError = null;
    _notify();
  }

  void onStartedAtChanged(DateTime value) {
    _startedAt = LocalDate.fromDateTime(value);
    _startedAtError = null;
    _finishedAtError = null;
    _notify();
  }

  void onFinishedAtChanged(DateTime value) {
    _finishedAt = LocalDate.fromDateTime(value);
    _finishedAtError = null;
    _notify();
  }

  void onRatingChanged(int? value) {
    _rating = value;
    _notify();
  }

  void onNoteChanged(String value) {
    _note = value;
    _notify();
  }

  void onCancelTapped() => _coordinator.didCancel();

  /// Validates the form and, if it is valid, saves. A second tap while the
  /// first is still running is ignored.
  Future<void> onSavePressed() async {
    if (_isSaving) return;
    _errorMessage = null;
    if (!_validate()) {
      _notify();
      return;
    }

    _isSaving = true;
    _notify();

    final item = _buildItem();
    final result = _original == null
        ? await _server.createItem(item)
        : await _server.updateItem(item);

    _isSaving = false;
    final error = result.errorOrNull;
    if (error == null) {
      _notify();
      _coordinator.didSave();
      return;
    }
    _errorMessage = error.message;
    _notify();
  }

  /// Fills the error of each invalid field. True when nothing is wrong.
  bool _validate() {
    _titleError = validateRequired(_title, field: 'O título');
    _specificError = validateOptionalPositiveInt(
      _specific,
      field: specificLabel,
    );

    _startedAtError = null;
    _finishedAtError = null;
    if (_status == ItemStatus.inProgress && _startedAt == null) {
      _startedAtError = 'Informe a data de início.';
    }
    if (_status == ItemStatus.done) {
      final started = _startedAt;
      final finished = _finishedAt;
      if (finished == null) {
        _finishedAtError = 'Informe a data de fim.';
      } else if (started != null && finished.isBefore(started)) {
        _finishedAtError =
            'A data de início não pode ser depois da data de fim.';
      }
    }

    return _titleError == null &&
        _specificError == null &&
        _startedAtError == null &&
        _finishedAtError == null;
  }

  /// The item as typed. What does not apply to the status or type is dropped
  /// by the repository.
  Item _buildItem() {
    final original = _original;
    final number = parseOptionalInt(_specific);
    final note = _note.trim();
    final author = _author.trim();
    return Item(
      id: original?.id ?? '',
      addedAt:
          original?.addedAt ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      type: _type,
      title: _title.trim(),
      status: _status,
      genre: _genre,
      startedAt: _status == ItemStatus.want ? null : _startedAt,
      finishedAt: _status == ItemStatus.done ? _finishedAt : null,
      rating: _status == ItemStatus.done ? _rating : null,
      note: note.isEmpty ? null : note,
      pages: _type == ItemType.book ? number : null,
      author: _type == ItemType.book && author.isNotEmpty ? author : null,
      seasons: _type == ItemType.series ? number : null,
      durationMinutes: _type == ItemType.movie ? number : null,
    );
  }

  /// The number of the item as text: pages, seasons or minutes.
  static String _specificOf(Item? item) {
    if (item == null) return '';
    final number = switch (item.type) {
      ItemType.book => item.pages,
      ItemType.series => item.seasons,
      ItemType.movie => item.durationMinutes,
    };
    return number?.toString() ?? '';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
