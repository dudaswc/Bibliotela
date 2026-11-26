import 'package:bibliotela_core/bibliotela_core.dart';
import 'package:bibliotela_design_system/bibliotela_design_system.dart';
import 'package:flutter/material.dart';

import 'library_presenter.dart';
import 'library_view_model.dart';

class LibraryView extends StatefulWidget {
  const LibraryView({required this.viewModel, super.key});

  final LibraryViewModel viewModel;

  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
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

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DsTopBar(
              title: 'Bibliotela',
              actions: [
                DsIconButton(
                  key: const Key('library_theme'),
                  icon: isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  tooltip: isDark ? 'Tema claro' : 'Tema escuro',
                  onPressed: viewModel.onThemeTapped,
                ),
                DsIconButton(
                  key: const Key('library_logout'),
                  icon: Icons.logout_rounded,
                  tooltip: 'Sair da conta',
                  onPressed: viewModel.onLogoutTapped,
                ),
              ],
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) => switch (viewModel.status) {
                  LibraryStatus.loading => const _Loading(),
                  LibraryStatus.error => DsStateView.error(
                    onAction: viewModel.load,
                  ),
                  LibraryStatus.loaded => _Loaded(viewModel: viewModel),
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: DsFab(
        key: const Key('library_new_item'),
        onPressed: viewModel.onNewItemTapped,
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: DsBottomTabs(
          selectedIndex: 0,
          onChanged: (index) {
            if (index == 1) viewModel.onProfileTabTapped();
          },
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppSpacing.lg),
    children: [
      const DsSkeletonSummaryCard(),
      const Gap.lg(),
      DsListCard(
        children: [
          for (var i = 0; i < 5; i++) DsSkeletonItemTile(showDivider: i < 4),
        ],
      ),
    ],
  );
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.viewModel});

  final LibraryViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final summary = viewModel.summary;
    final genres = viewModel.genreShares;
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: ListView(
        key: const Key('library_list'),
        physics: const AlwaysScrollableScrollPhysics(),
        // Room at the end so the button does not cover the last item.
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          96,
        ),
        children: [
          if (summary != null)
            DsSummaryCard(
              year: viewModel.year,
              years: viewModel.years,
              onYearChanged: viewModel.onYearChanged,
              booksFinished: summary.books.finished,
              pagesRead: summary.books.pages,
              movies: summary.movies.finished,
              series: summary.series.finished,
              averageRating: summary.averageRating,
            ),
          const Gap.lg(),
          if (genres.isNotEmpty) ...[
            const DsSectionHeader('Por gênero'),
            for (final genre in genres) ...[
              DsGenreBar(
                label: genre.label,
                count: genre.count,
                share: genre.share,
              ),
              const Gap.md(),
            ],
            const Gap.sm(),
          ],
          DsSearchField(
            key: ValueKey('library_search_${viewModel.searchEpoch}'),
            initialText: viewModel.query,
            onChanged: viewModel.onQueryChanged,
          ),
          const Gap.md(),
          DsSegmentedControl<ItemStatus?>(
            options: const [
              DsSegment<ItemStatus?>(value: null, label: 'Todos'),
              DsSegment<ItemStatus?>(value: ItemStatus.want, label: 'Quero'),
              DsSegment<ItemStatus?>(
                value: ItemStatus.inProgress,
                label: 'Em andamento',
              ),
              DsSegment<ItemStatus?>(
                value: ItemStatus.done,
                label: 'Concluídos',
              ),
            ],
            value: viewModel.statusFilter,
            onChanged: viewModel.onStatusChanged,
          ),
          const Gap.md(),
          _TypeChips(viewModel: viewModel),
          const Gap.lg(),
          if (viewModel.isUpdatingList)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Center(child: DsSpinner(size: 24)),
            ),
          if (viewModel.isEmpty)
            SizedBox(
              height: 320,
              child: viewModel.hasActiveFilters
                  ? DsStateView.emptyFiltered(onAction: viewModel.onClearFilters)
                  : const DsStateView.empty(),
            )
          else
            for (final group in viewModel.groups) ...[
              DsSectionHeader(group.title),
              DsListCard(
                children: [
                  for (var i = 0; i < group.items.length; i++)
                    DsItemTile(
                      key: Key('item_${group.items[i].id}'),
                      type: mediaTypeOf(group.items[i].type),
                      title: group.items[i].title,
                      subtitle: subtitleOf(group.items[i]),
                      status: mediaStatusOf(group.items[i].status),
                      rating: group.items[i].rating,
                      dateLabel: dateLabelOf(group.items[i]),
                      showDivider: i != group.items.length - 1,
                      onTap: () => viewModel.onItemTapped(group.items[i]),
                    ),
                ],
              ),
              const Gap.lg(),
            ],
        ],
      ),
    );
  }
}

/// "Todos os tipos", "Livros", "Séries" and "Filmes".
class _TypeChips extends StatelessWidget {
  const _TypeChips({required this.viewModel});

  final LibraryViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    const options = <(ItemType?, String)>[
      (null, 'Todos os tipos'),
      (ItemType.book, 'Livros'),
      (ItemType.series, 'Séries'),
      (ItemType.movie, 'Filmes'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final option in options) ...[
            DsFilterChip(
              label: option.$2,
              selected: viewModel.typeFilter == option.$1,
              onTap: () => viewModel.onTypeChanged(option.$1),
            ),
            const HGap.sm(),
          ],
        ],
      ),
    );
  }
}
