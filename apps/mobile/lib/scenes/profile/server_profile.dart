import 'package:bibliotela_core/bibliotela_core.dart';

/// Backend used by the profile scene.
abstract interface class ServerProfile {
  Future<Result<User>> fetchProfile();

  Future<Result<User>> saveProfile({required String name, String? avatarUrl});

  /// Ends the session.
  Future<void> logout();
}

/// Offline [ServerProfile] for development and previews: the sample user.
class DefaultServerProfile implements ServerProfile {
  DefaultServerProfile({UserRepository? users, AuthRepository? auth})
    : _users = users ?? InMemoryUserRepository(),
      _auth = auth ?? InMemoryAuthRepository();

  final UserRepository _users;
  final AuthRepository _auth;

  @override
  Future<Result<User>> fetchProfile() => _users.getProfile();

  @override
  Future<Result<User>> saveProfile({required String name, String? avatarUrl}) =>
      _users.updateProfile(name: name, avatarUrl: avatarUrl);

  @override
  Future<void> logout() async {
    await _auth.logout();
  }
}

/// Real [ServerProfile], talking to the Bibliotela API.
class ServerProfileImpl implements ServerProfile {
  const ServerProfileImpl({
    required UserRepository users,
    required AuthRepository auth,
  }) : _users = users,
       _auth = auth;

  final UserRepository _users;
  final AuthRepository _auth;

  @override
  Future<Result<User>> fetchProfile() => _users.getProfile();

  @override
  Future<Result<User>> saveProfile({required String name, String? avatarUrl}) =>
      _users.updateProfile(name: name, avatarUrl: avatarUrl);

  @override
  Future<void> logout() async {
    // The local session is cleared even if the server says the token is gone.
    await _auth.logout();
  }
}
