import 'package:flutter/widgets.dart';

import '../../app_dependencies.dart';
import '../../navigation/app_navigation.dart';
import 'profile_coordinator.dart';
import 'profile_view.dart';
import 'profile_view_model.dart';
import 'server_profile.dart';

/// Assembles the profile scene, injecting its dependencies into the
/// ViewModel.
abstract final class ProfileFactory {
  static Widget make(
    AppDependencies dependencies, {
    required AppNavigation navigation,
  }) {
    final viewModel = ProfileViewModel(
      server: ServerProfileImpl(
        users: dependencies.users,
        auth: dependencies.auth,
      ),
      coordinator: DefaultProfileCoordinator(navigation: navigation),
    );
    return ProfileView(viewModel: viewModel);
  }
}
