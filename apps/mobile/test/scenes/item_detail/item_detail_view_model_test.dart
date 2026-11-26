import 'package:bibliotela/scenes/item_detail/item_detail_coordinator.dart';
import 'package:bibliotela/scenes/item_detail/item_detail_view_model.dart';
import 'package:bibliotela/scenes/item_detail/server_item_detail.dart';
import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:flutter_test/flutter_test.dart';

class _Coordinator implements ItemDetailCoordinator {
  int backs = 0;
  int deleted = 0;
  final edited = <Item>[];

  @override
  void didGoBack() => backs++;

  @override
  Future<void> didTapEdit(Item item) async => edited.add(item);

  @override
  void didDelete() => deleted++;
}

void main() {
  late InMemoryItemRepository items;
  late _Coordinator coordinator;
  late String itemId;

  ItemDetailViewModel make(String id) => ItemDetailViewModel(
    server: DefaultServerItemDetail(items: items),
    coordinator: coordinator,
    itemId: id,
  );

  setUp(() {
    items = InMemoryItemRepository();
    coordinator = _Coordinator();
    itemId = items.items.first.id;
  });

  test('starts loading', () {
    final viewModel = make(itemId);
    expect(viewModel.status, ItemDetailStatus.loading);
    expect(viewModel.item, isNull);
    viewModel.dispose();
  });

  test('load reads the item', () async {
    final viewModel = make(itemId);
    await viewModel.load();
    expect(viewModel.status, ItemDetailStatus.loaded);
    expect(viewModel.item?.id, itemId);
    viewModel.dispose();
  });

  test('an unknown item becomes the error state', () async {
    final viewModel = make('nope');
    await viewModel.load();
    expect(viewModel.status, ItemDetailStatus.error);
    expect(viewModel.errorMessage, const NotFoundError('nope').message);
    viewModel.dispose();
  });

  test('delete removes the item and tells the coordinator', () async {
    final viewModel = make(itemId);
    await viewModel.load();
    final deleted = await viewModel.onDeleteConfirmed();
    expect(deleted, isTrue);
    expect(coordinator.deleted, 1);
    expect((await items.getById(itemId)).isFailure, isTrue);
    viewModel.dispose();
  });

  test('edit tells the coordinator and reads the item again', () async {
    final viewModel = make(itemId);
    await viewModel.load();
    await viewModel.onEditTapped();
    expect(coordinator.edited.single.id, itemId);
    expect(viewModel.status, ItemDetailStatus.loaded);
    viewModel.dispose();
  });

  test('back tells the coordinator', () {
    final viewModel = make(itemId)..onBackTapped();
    expect(coordinator.backs, 1);
    viewModel.dispose();
  });
}
