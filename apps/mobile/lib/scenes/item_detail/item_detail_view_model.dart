import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'item_detail_coordinator.dart';
import 'server_item_detail.dart';

enum ItemDetailStatus { loading, loaded, error }

/// State and actions of the item detail scene.
class ItemDetailViewModel extends ChangeNotifier {
  ItemDetailViewModel({
    required ServerItemDetail server,
    required ItemDetailCoordinator coordinator,
    required String itemId,
  }) : _server = server,
       _coordinator = coordinator,
       _itemId = itemId;

  final ServerItemDetail _server;
  final ItemDetailCoordinator _coordinator;
  final String _itemId;

  ItemDetailStatus _status = ItemDetailStatus.loading;
  Item? _item;
  String? _errorMessage;
  bool _isDeleting = false;
  bool _disposed = false;

  ItemDetailStatus get status => _status;

  Item? get item => _item;

  /// The reason of the last failure, in Portuguese.
  String? get errorMessage => _errorMessage;

  bool get isDeleting => _isDeleting;

  /// Reads the item. With [silent], the item already on screen stays there
  /// while the new one is being read (after an edition).
  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _status = ItemDetailStatus.loading;
      _errorMessage = null;
      _notify();
    }
    final result = await _server.fetchItem(_itemId);
    switch (result) {
      case Ok(:final value):
        _item = value;
        _status = ItemDetailStatus.loaded;
        _errorMessage = null;
      case Failure(:final error):
        _status = ItemDetailStatus.error;
        _errorMessage = error.message;
    }
    _notify();
  }

  void onBackTapped() => _coordinator.didGoBack();

  /// Opens the form and, when the person comes back, reads the item again.
  Future<void> onEditTapped() async {
    final current = _item;
    if (current == null) return;
    await _coordinator.didTapEdit(current);
    if (_disposed) return;
    await load(silent: true);
  }

  /// The person already confirmed. Returns false when it failed, with the
  /// reason in [errorMessage].
  Future<bool> onDeleteConfirmed() async {
    if (_isDeleting) return false;
    _isDeleting = true;
    _errorMessage = null;
    _notify();

    final result = await _server.deleteItem(_itemId);

    _isDeleting = false;
    final error = result.errorOrNull;
    if (error != null) {
      _errorMessage = error.message;
      _notify();
      return false;
    }
    _notify();
    _coordinator.didDelete();
    return true;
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
