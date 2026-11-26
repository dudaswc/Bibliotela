import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'profile_coordinator.dart';
import 'server_profile.dart';

enum ProfileStatus { loading, loaded, error }

/// State and actions of the profile scene.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required ServerProfile server,
    required ProfileCoordinator coordinator,
  }) : _server = server,
       _coordinator = coordinator;

  final ServerProfile _server;
  final ProfileCoordinator _coordinator;

  ProfileStatus _status = ProfileStatus.loading;
  User? _user;
  String _name = '';
  String _avatarUrl = '';
  String? _nameError;
  String? _errorMessage;
  String? _successMessage;
  bool _isSaving = false;
  bool _disposed = false;

  ProfileStatus get status => _status;

  /// The saved profile: what the top of the screen shows.
  User? get user => _user;

  /// The text of the name field.
  String get name => _name;

  /// The text of the photo field.
  String get avatarUrl => _avatarUrl;

  String? get nameError => _nameError;

  /// A failure to load or to save, in Portuguese.
  String? get errorMessage => _errorMessage;

  /// "Perfil atualizado." after saving.
  String? get successMessage => _successMessage;

  bool get isSaving => _isSaving;

  /// "11/03/2024", when the person joined.
  String? get memberSince {
    final created = _user?.createdAt;
    if (created == null) return null;
    return formatLocalDate(LocalDate.fromDateTime(created.toLocal()));
  }

  Future<void> load() async {
    _status = ProfileStatus.loading;
    _errorMessage = null;
    _notify();

    final result = await _server.fetchProfile();
    switch (result) {
      case Ok(:final value):
        _user = value;
        _name = value.name;
        _avatarUrl = value.avatarUrl ?? '';
        _status = ProfileStatus.loaded;
      case Failure(:final error):
        _status = ProfileStatus.error;
        _errorMessage = error.message;
    }
    _notify();
  }

  void onNameChanged(String value) {
    _name = value;
    _nameError = null;
    _successMessage = null;
    _errorMessage = null;
    _notify();
  }

  void onAvatarUrlChanged(String value) {
    _avatarUrl = value;
    _successMessage = null;
    _errorMessage = null;
    _notify();
  }

  /// Validates the name and, if it is valid, saves. A second tap while the
  /// first is still running is ignored.
  Future<void> onSavePressed() async {
    if (_isSaving) return;
    _successMessage = null;
    _errorMessage = null;
    _nameError = validateRequired(_name, field: 'O nome');
    if (_nameError != null) {
      _notify();
      return;
    }

    _isSaving = true;
    _notify();

    final url = _avatarUrl.trim();
    final result = await _server.saveProfile(
      name: _name.trim(),
      avatarUrl: url.isEmpty ? null : url,
    );

    _isSaving = false;
    switch (result) {
      case Ok(:final value):
        _user = value;
        _successMessage = 'Perfil atualizado.';
      case Failure(:final error):
        _errorMessage = error.message;
    }
    _notify();
  }

  void onLibraryTabTapped() => _coordinator.didSelectLibraryTab();

  Future<void> onLogoutTapped() async {
    await _server.logout();
    _coordinator.didLogout();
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
