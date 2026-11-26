import 'package:bibliotela/scenes/item_form/item_form_coordinator.dart';
import 'package:bibliotela/scenes/item_form/item_form_view_model.dart';
import 'package:bibliotela/scenes/item_form/server_item_form.dart';
import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:flutter_test/flutter_test.dart';

class _Coordinator implements ItemFormCoordinator {
  int saved = 0;
  int cancelled = 0;

  @override
  void didSave() => saved++;

  @override
  void didCancel() => cancelled++;
}

void main() {
  late InMemoryItemRepository items;
  late _Coordinator coordinator;
  late int before;

  ItemFormViewModel make({Item? item}) => ItemFormViewModel(
    server: DefaultServerItemForm(items: items),
    coordinator: coordinator,
    item: item,
  );

  setUp(() {
    items = InMemoryItemRepository();
    coordinator = _Coordinator();
    before = items.items.length;
  });

  test('a new form starts as a book the person wants', () {
    final viewModel = make();
    expect(viewModel.isEditing, isFalse);
    expect(viewModel.type, ItemType.book);
    expect(viewModel.status, ItemStatus.want);
    expect(viewModel.showStartedAt, isFalse);
    expect(viewModel.showFinishedAt, isFalse);
    expect(viewModel.showRating, isFalse);
    viewModel.dispose();
  });

  test('an empty form is not saved', () async {
    final viewModel = make();
    await viewModel.onSavePressed();
    expect(viewModel.titleError, 'O título é obrigatório.');
    expect(coordinator.saved, 0);
    expect(items.items.length, before);
    viewModel.dispose();
  });

  test('an item the person wants is created with only the title', () async {
    final viewModel = make()..onTitleChanged('Dom Casmurro');
    await viewModel.onSavePressed();
    expect(coordinator.saved, 1);
    expect(items.items.length, before + 1);
    expect(items.items.any((item) => item.title == 'Dom Casmurro'), isTrue);
    viewModel.dispose();
  });

  test('in progress needs the start date', () async {
    final viewModel = make()
      ..onTitleChanged('Duna Messias')
      ..onStatusChanged(ItemStatus.inProgress);
    expect(viewModel.showStartedAt, isTrue);
    await viewModel.onSavePressed();
    expect(viewModel.startedAtError, 'Informe a data de início.');
    expect(coordinator.saved, 0);
    viewModel.onStartedAtChanged(DateTime(2026, 5, 10));
    await viewModel.onSavePressed();
    expect(coordinator.saved, 1);
    viewModel.dispose();
  });

  test('done needs the end date, and it cannot be before the start', () async {
    final viewModel = make()
      ..onTitleChanged('Persuasão')
      ..onStatusChanged(ItemStatus.done);
    await viewModel.onSavePressed();
    expect(viewModel.finishedAtError, 'Informe a data de fim.');

    viewModel
      ..onStartedAtChanged(DateTime(2026, 5, 10))
      ..onFinishedAtChanged(DateTime(2026, 5, 1));
    await viewModel.onSavePressed();
    expect(
      viewModel.finishedAtError,
      'A data de início não pode ser depois da data de fim.',
    );
    expect(coordinator.saved, 0);

    viewModel.onFinishedAtChanged(DateTime(2026, 5, 20));
    await viewModel.onSavePressed();
    expect(coordinator.saved, 1);
    viewModel.dispose();
  });

  test('going back to "want" clears the dates and the rating', () {
    final viewModel = make()
      ..onStatusChanged(ItemStatus.done)
      ..onStartedAtChanged(DateTime(2026, 1, 2))
      ..onFinishedAtChanged(DateTime(2026, 1, 20))
      ..onRatingChanged(8)
      ..onStatusChanged(ItemStatus.want);
    expect(viewModel.startedAt, isNull);
    expect(viewModel.finishedAt, isNull);
    expect(viewModel.rating, isNull);
    viewModel.dispose();
  });

  test('pages must be greater than zero', () async {
    final viewModel = make()
      ..onTitleChanged('Livro')
      ..onSpecificChanged('0');
    await viewModel.onSavePressed();
    expect(viewModel.specificError, 'Páginas precisa ser maior que zero.');
    expect(coordinator.saved, 0);
    viewModel.dispose();
  });

  test('changing the type clears the number', () {
    final viewModel = make()
      ..onSpecificChanged('300')
      ..onTypeChanged(ItemType.movie);
    expect(viewModel.specific, '');
    expect(viewModel.specificLabel, 'Duração em minutos');
    expect(viewModel.showAuthor, isFalse);
    viewModel.dispose();
  });

  test('editing keeps the id and saves the change', () async {
    final original = items.items.first;
    final viewModel = make(item: original)..onTitleChanged('Título novo');
    expect(viewModel.isEditing, isTrue);
    await viewModel.onSavePressed();
    expect(coordinator.saved, 1);
    expect(items.items.length, before);
    final updated = (await items.getById(original.id)).valueOrNull;
    expect(updated?.title, 'Título novo');
    viewModel.dispose();
  });

  test('cancel tells the coordinator', () {
    final viewModel = make()..onCancelTapped();
    expect(coordinator.cancelled, 1);
    viewModel.dispose();
  });

  test('the genre of the item stays in the options', () async {
    final original = items.items.first.copyWith(genre: () => 'Culinária');
    final viewModel = make(item: original);
    expect(viewModel.genreOptions, ['Culinária']);
    await viewModel.loadGenres();
    expect(viewModel.genreOptions, [...SampleData.genres, 'Culinária']);
    viewModel.dispose();
  });
}
