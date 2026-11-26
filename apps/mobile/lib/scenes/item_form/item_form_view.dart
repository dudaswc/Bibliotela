import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:bibliotela_design_system/bibliotela_design_system.dart';
import 'package:flutter/material.dart';

import '../library/library_presenter.dart';
import 'item_form_view_model.dart';

class ItemFormView extends StatefulWidget {
  const ItemFormView({required this.viewModel, super.key});

  final ItemFormViewModel viewModel;

  @override
  State<ItemFormView> createState() => _ItemFormViewState();
}

class _ItemFormViewState extends State<ItemFormView> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.loadGenres();
  }

  @override
  void dispose() {
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) => Column(
            children: [
              DsTopBar(
                title: viewModel.isEditing ? 'Editar item' : 'Novo item',
                onBack: viewModel.onCancelTapped,
              ),
              Expanded(child: _Fields(viewModel: viewModel)),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: DsActionButton(
                  key: const Key('form_save'),
                  viewModel: ActionButtonViewModel(
                    label: 'Salvar',
                    state: viewModel.isSaving
                        ? ComponentState.loading
                        : ComponentState.defaultState,
                  ),
                  onPressed: viewModel.onSavePressed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Fields extends StatelessWidget {
  const _Fields({required this.viewModel});

  final ItemFormViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final mediaType = mediaTypeOf(viewModel.type);
    return ListView(
      key: const Key('form_fields'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        DsSegmentedControl<ItemType>(
          options: const [
            DsSegment<ItemType>(value: ItemType.book, label: 'Livro'),
            DsSegment<ItemType>(value: ItemType.series, label: 'Série'),
            DsSegment<ItemType>(value: ItemType.movie, label: 'Filme'),
          ],
          value: viewModel.type,
          onChanged: viewModel.onTypeChanged,
        ),
        const Gap.lg(),
        DsTextField(
          key: const Key('form_title'),
          label: 'Título',
          initialText: viewModel.title,
          errorText: viewModel.titleError,
          textInputAction: TextInputAction.next,
          onChanged: viewModel.onTitleChanged,
        ),
        const Gap.md(),
        DsDropdown<String?>(
          key: const Key('form_genre'),
          label: 'Gênero',
          value: viewModel.genre,
          items: [
            const DsDropdownItem<String?>(value: null, label: 'Sem gênero'),
            for (final genre in viewModel.genreOptions)
              DsDropdownItem<String?>(value: genre, label: genre),
          ],
          onChanged: viewModel.onGenreChanged,
        ),
        const Gap.md(),
        const DsFieldLabel('Status'),
        const Gap.sm(),
        DsSegmentedControl<ItemStatus>(
          options: [
            for (final status in ItemStatus.values)
              DsSegment<ItemStatus>(
                value: status,
                label: statusLabel(mediaStatusOf(status), mediaType),
              ),
          ],
          value: viewModel.status,
          onChanged: viewModel.onStatusChanged,
        ),
        if (viewModel.showStartedAt) ...[
          const Gap.md(),
          DsDateField(
            key: const Key('form_started_at'),
            label: 'Data de início',
            value: viewModel.startedAt?.toDateTime(),
            errorText: viewModel.startedAtError,
            onChanged: viewModel.onStartedAtChanged,
          ),
        ],
        if (viewModel.showFinishedAt) ...[
          const Gap.md(),
          DsDateField(
            key: const Key('form_finished_at'),
            label: 'Data de fim',
            value: viewModel.finishedAt?.toDateTime(),
            errorText: viewModel.finishedAtError,
            onChanged: viewModel.onFinishedAtChanged,
          ),
        ],
        const Gap.md(),
        DsTextField(
          // A new field per type, so pages do not turn into minutes.
          key: ValueKey('form_specific_${viewModel.type.name}'),
          label: viewModel.specificLabel,
          initialText: viewModel.specific,
          errorText: viewModel.specificError,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          onChanged: viewModel.onSpecificChanged,
        ),
        if (viewModel.showAuthor) ...[
          const Gap.md(),
          DsTextField(
            key: const Key('form_author'),
            label: 'Autor',
            initialText: viewModel.author,
            textInputAction: TextInputAction.next,
            onChanged: viewModel.onAuthorChanged,
          ),
        ],
        if (viewModel.showRating) ...[
          const Gap.lg(),
          const DsSectionHeader('Nota'),
          DsStarRatingInput(
            key: const Key('form_rating'),
            value: viewModel.rating,
            onChanged: viewModel.onRatingChanged,
          ),
        ],
        const Gap.md(),
        DsTextArea(
          key: const Key('form_note'),
          initialText: viewModel.note,
          onChanged: viewModel.onNoteChanged,
        ),
        if (viewModel.errorMessage != null) ...[
          const Gap.md(),
          DsInlineMessage(viewModel.errorMessage!),
        ],
      ],
    );
  }
}
