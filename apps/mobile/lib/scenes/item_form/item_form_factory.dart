import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:flutter/widgets.dart';

import '../../app_dependencies.dart';
import '../../navigation/app_navigation.dart';
import 'item_form_coordinator.dart';
import 'item_form_view.dart';
import 'item_form_view_model.dart';
import 'server_item_form.dart';

/// Assembles the item form scene, injecting its dependencies into the
/// ViewModel. Pass [item] to edit it.
abstract final class ItemFormFactory {
  static Widget make(
    AppDependencies dependencies, {
    required AppNavigation navigation,
    Item? item,
  }) {
    final viewModel = ItemFormViewModel(
      server: ServerItemFormImpl(
        items: dependencies.items,
        genres: dependencies.genres,
      ),
      coordinator: DefaultItemFormCoordinator(navigation: navigation),
      item: item,
    );
    return ItemFormView(viewModel: viewModel);
  }
}
