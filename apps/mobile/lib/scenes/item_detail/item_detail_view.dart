import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:bibliotela_design_system/bibliotela_design_system.dart';
import 'package:flutter/material.dart';

import '../library/library_presenter.dart';
import 'item_detail_view_model.dart';

class ItemDetailView extends StatefulWidget {
  const ItemDetailView({required this.viewModel, super.key});

  final ItemDetailViewModel viewModel;

  @override
  State<ItemDetailView> createState() => _ItemDetailViewState();
}

class _ItemDetailViewState extends State<ItemDetailView> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.load();
  }

  @override
  void dispose() {
    widget.viewModel.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDsConfirmDialog(
      context,
      title: 'Excluir item?',
      message: 'Essa ação não pode ser desfeita.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!confirmed) return;
    final deleted = await widget.viewModel.onDeleteConfirmed();
    if (!deleted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.viewModel.errorMessage ?? 'Não foi possível excluir.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final item = viewModel.item;
            return Column(
              children: [
                DsTopBar(
                  title: 'Item',
                  onBack: viewModel.onBackTapped,
                  actions: [
                    if (item != null) ...[
                      DsIconButton(
                        key: const Key('detail_edit'),
                        icon: Icons.edit_outlined,
                        tooltip: 'Editar',
                        onPressed: viewModel.onEditTapped,
                      ),
                      DsIconButton(
                        key: const Key('detail_delete'),
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Excluir',
                        danger: true,
                        onPressed: _confirmDelete,
                      ),
                    ],
                  ],
                ),
                Expanded(
                  child: switch (viewModel.status) {
                    ItemDetailStatus.loading => const Center(
                      child: DsSpinner(size: 32),
                    ),
                    ItemDetailStatus.error => DsStateView.error(
                      onAction: viewModel.load,
                    ),
                    ItemDetailStatus.loaded =>
                      item == null ? const SizedBox.shrink() : _Content(item),
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content(this.item);

  final Item item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = mediaTypeOf(item.type);
    final rating = item.rating;
    final rows = _rows(item);
    return ListView(
      key: const Key('detail_content'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DsMediaCover(type: type, large: true),
            const HGap.lg(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: AppTypography.headlineMedium.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                  if (item.type == ItemType.book) ...[
                    const Gap.xs(),
                    Text(
                      item.author ?? 'Autor não informado',
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ],
                  const Gap.md(),
                  DsStatusChip(status: mediaStatusOf(item.status), type: type),
                ],
              ),
            ),
          ],
        ),
        const Gap.lg(),
        if (item.status == ItemStatus.done && rating != null)
          Row(
            children: [
              DsStarRating(rating: rating, size: DsStarSize.large),
              const HGap.md(),
              Flexible(
                child: Text(
                  ratingLabel(rating),
                  style: AppTypography.bodySmallStrong.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
            ],
          )
        else
          Text(
            'Sem nota',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.onSurfaceMuted,
            ),
          ),
        const Gap.lg(),
        for (var i = 0; i < rows.length; i++)
          DsDetailRow(
            label: rows[i].$1,
            value: rows[i].$2,
            showDivider: i != rows.length - 1,
          ),
        const Gap.lg(),
        const DsSectionHeader('Observação'),
        DsNoteCard(text: item.note),
        const Gap.md(),
        DsCaption(
          'Adicionado em ${formatLocalDate(LocalDate.fromDateTime(item.addedAt.toLocal()))}',
        ),
      ],
    );
  }

  /// The data lines of the item: label and value.
  static List<(String, String?)> _rows(Item item) {
    final started = item.startedAt;
    final finished = item.finishedAt;
    final pages = item.pages;
    final seasons = item.seasons;
    final minutes = item.durationMinutes;
    return [
      ('Tipo', mediaTypeOf(item.type).label),
      ('Gênero', item.genre),
      ('Início', started == null ? null : formatLocalDate(started)),
      ('Fim', finished == null ? null : formatLocalDate(finished)),
      switch (item.type) {
        ItemType.book => ('Páginas', pages?.toString()),
        ItemType.series => ('Temporadas', seasons?.toString()),
        ItemType.movie => (
          'Duração',
          minutes == null ? null : formatDuration(minutes),
        ),
      },
    ];
  }
}
