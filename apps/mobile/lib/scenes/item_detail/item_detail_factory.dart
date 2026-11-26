import 'package:flutter/widgets.dart';

import '../../app_dependencies.dart';
import '../../navigation/app_navigation.dart';
import 'item_detail_coordinator.dart';
import 'item_detail_view.dart';
import 'item_detail_view_model.dart';
import 'server_item_detail.dart';

/// Assembles the item detail scene, injecting its dependencies into the
/// ViewModel.
abstract final class ItemDetailFactory {
  static Widget make(
    AppDependencies dependencies, {
    required AppNavigation navigation,
    required String itemId,
  }) {
    final viewModel = ItemDetailViewModel(
      server: ServerItemDetailImpl(items: dependencies.items),
      coordinator: DefaultItemDetailCoordinator(navigation: navigation),
      itemId: itemId,
    );
    return ItemDetailView(viewModel: viewModel);
  }
}
