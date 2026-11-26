import 'package:bibliotela_design_system/bibliotela_design_system.dart';
import 'package:flutter/material.dart';

import 'profile_view_model.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({required this.viewModel, super.key});

  final ProfileViewModel viewModel;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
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
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const DsTopBar(title: 'Perfil'),
            Expanded(
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) => switch (viewModel.status) {
                  ProfileStatus.loading => const Center(
                    child: DsSpinner(size: 32),
                  ),
                  ProfileStatus.error => DsStateView.error(
                    onAction: viewModel.load,
                  ),
                  ProfileStatus.loaded => _Content(viewModel: viewModel),
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: DsBottomTabs(
          selectedIndex: 1,
          onChanged: (index) {
            if (index == 0) viewModel.onLibraryTabTapped();
          },
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.viewModel});

  final ProfileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final user = viewModel.user;
    if (user == null) return const SizedBox.shrink();
    final since = viewModel.memberSince;
    return ListView(
      key: const Key('profile_content'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Center(child: DsAvatar(name: user.name, size: 96)),
        const Gap.md(),
        Text(
          user.name,
          textAlign: TextAlign.center,
          style: AppTypography.headlineMedium.copyWith(color: colors.onSurface),
        ),
        const Gap.xs(),
        Text(
          user.email,
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium.copyWith(
            color: colors.onSurfaceMuted,
          ),
        ),
        if (since != null) ...[
          const Gap.xs(),
          Text(
            'Na Bibliotela desde $since',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: colors.onSurfaceMuted,
            ),
          ),
        ],
        const Gap.xl(),
        const DsSectionHeader('Dados'),
        DsTextField(
          key: const Key('profile_name'),
          label: 'Nome',
          prefixIcon: Icons.person_outline_rounded,
          initialText: viewModel.name,
          errorText: viewModel.nameError,
          textInputAction: TextInputAction.next,
          onChanged: viewModel.onNameChanged,
        ),
        const Gap.md(),
        DsTextField(
          key: const Key('profile_avatar_url'),
          label: 'URL da foto',
          hint: 'https://',
          prefixIcon: Icons.image_outlined,
          initialText: viewModel.avatarUrl,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          onChanged: viewModel.onAvatarUrlChanged,
        ),
        const Gap.lg(),
        if (viewModel.successMessage != null) ...[
          DsInlineMessage(viewModel.successMessage!, kind: DsInlineKind.success),
          const Gap.md(),
        ],
        if (viewModel.errorMessage != null) ...[
          DsInlineMessage(viewModel.errorMessage!),
          const Gap.md(),
        ],
        DsActionButton(
          key: const Key('profile_save'),
          viewModel: ActionButtonViewModel(
            label: 'Salvar',
            state: viewModel.isSaving
                ? ComponentState.loading
                : ComponentState.defaultState,
          ),
          onPressed: viewModel.onSavePressed,
        ),
        const Gap.md(),
        DsActionButton(
          key: const Key('profile_logout'),
          viewModel: const ActionButtonViewModel(
            label: 'Sair da conta',
            variant: ActionButtonVariant.secondary,
            icon: Icons.logout_rounded,
          ),
          onPressed: viewModel.onLogoutTapped,
        ),
      ],
    );
  }
}
