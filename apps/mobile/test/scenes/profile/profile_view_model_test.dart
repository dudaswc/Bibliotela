import 'package:bibliotela/scenes/profile/profile_coordinator.dart';
import 'package:bibliotela/scenes/profile/profile_view_model.dart';
import 'package:bibliotela/scenes/profile/server_profile.dart';
import 'package:flutter_test/flutter_test.dart';

class _Coordinator implements ProfileCoordinator {
  int logouts = 0;
  int libraryTabs = 0;

  @override
  void didLogout() => logouts++;

  @override
  void didSelectLibraryTab() => libraryTabs++;
}

void main() {
  late _Coordinator coordinator;
  late ProfileViewModel viewModel;

  setUp(() {
    coordinator = _Coordinator();
    viewModel = ProfileViewModel(
      server: DefaultServerProfile(),
      coordinator: coordinator,
    );
  });
  tearDown(() => viewModel.dispose());

  test('starts loading', () {
    expect(viewModel.status, ProfileStatus.loading);
    expect(viewModel.user, isNull);
  });

  test('load reads the profile of the sample user', () async {
    await viewModel.load();
    expect(viewModel.status, ProfileStatus.loaded);
    expect(viewModel.user?.name, 'Ana Ribeiro');
    expect(viewModel.name, 'Ana Ribeiro');
    expect(viewModel.memberSince, '11/03/2024');
  });

  test('an empty name is not saved', () async {
    await viewModel.load();
    viewModel.onNameChanged('   ');
    await viewModel.onSavePressed();
    expect(viewModel.nameError, 'O nome é obrigatório.');
    expect(viewModel.successMessage, isNull);
    expect(viewModel.user?.name, 'Ana Ribeiro');
  });

  test('saving updates the profile and says so', () async {
    await viewModel.load();
    viewModel.onNameChanged('Ana Maria');
    await viewModel.onSavePressed();
    expect(viewModel.user?.name, 'Ana Maria');
    expect(viewModel.successMessage, 'Perfil atualizado.');
    expect(viewModel.errorMessage, isNull);
  });

  test('typing again hides the success message', () async {
    await viewModel.load();
    viewModel.onNameChanged('Ana Maria');
    await viewModel.onSavePressed();
    viewModel.onNameChanged('Ana Maria S');
    expect(viewModel.successMessage, isNull);
  });

  test('the Library tab tells the coordinator', () {
    viewModel.onLibraryTabTapped();
    expect(coordinator.libraryTabs, 1);
  });

  test('logout ends the session and tells the coordinator', () async {
    await viewModel.onLogoutTapped();
    expect(coordinator.logouts, 1);
  });
}
