import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'workspace_general_view.dart';
import '../../../../shared/presentation/widgets/planner_page.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/failure.dart';
import '../../../../features/github_integrations/domain/entities/connected_repository.dart';
import '../../../../features/github_integrations/presentation/view_models/github_integration_view_model.dart';
import '../../../../shared/presentation/formatters/date_time_formatter.dart';
import '../../../../shared/presentation/widgets/app_avatar.dart';
import '../../../../shared/presentation/widgets/app_badge.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_confirm_dialog.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';
import '../../../../shared/presentation/widgets/app_loading.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../domain/entities/invitation.dart';
import '../../domain/entities/workspace.dart';
import '../../domain/entities/workspace_member.dart';
import '../view_models/workspace_view_model.dart';

enum WorkspaceManagementTab {
  repositories,
  members,
  joinAndInvites,
  generalAndSecurity,
}

/// Unified Figma `05 · Workspace Settings & GitHub Repositories` (node `28:2` & `M05`)
/// serving `/repositories`, `/members`, and `/settings` with consistent sub-tabs.
class WorkspaceManagementView extends ConsumerStatefulWidget {
  const WorkspaceManagementView({
    super.key,
    required this.workspaceId,
    required this.initialTab,
  });

  final String workspaceId;
  final WorkspaceManagementTab initialTab;

  @override
  ConsumerState<WorkspaceManagementView> createState() =>
      _WorkspaceManagementViewState();
}

class _WorkspaceManagementViewState
    extends ConsumerState<WorkspaceManagementView> {
  late WorkspaceManagementTab _tab;
  final _inviteEmailCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  void didUpdateWidget(covariant WorkspaceManagementView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tab = widget.initialTab;
    }
  }

  @override
  void dispose() {
    _inviteEmailCtrl.dispose();
    super.dispose();
  }

  Future<void> _showConnectRepoDialog(Workspace workspace) async {
    final installCtrl = TextEditingController(
      text: workspace.repositories.isNotEmpty
          ? workspace.repositories.first.installationId
          : '',
    );
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => Consumer(
        builder: (context, ref, _) {
          final ghState = ref.watch(githubIntegrationViewModelProvider);
          final ghVm = ref.read(githubIntegrationViewModelProvider.notifier);
          return AlertDialog(
            title: Text(
              AppStrings.workspacesKetNoiGithubRepository,
              style: AppTypography.h3,
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.workspacesBuoc1MoTrangCaiDatGithub,
                    style: AppTypography.bodyS,
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    label:
                        AppStrings.workspacesMoCaiDatGithubAppInstallationLink,
                    variant: AppButtonVariant.outline,
                    size: AppButtonSize.sm,
                    svgIcon: PlannerAssets.iconExternalLink,
                    isLoading: ghState.isBusy,
                    onPressed: () => ghVm.launchGithubAppInstall(workspace.id),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Divider(height: 1),
                  ),
                  Text(
                    AppStrings.workspacesBuoc2NhapInstallationIdDaCap,
                    style: AppTypography.bodyS,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: installCtrl,
                          decoration: const InputDecoration(
                            hintText:
                                AppStrings.workspacesInstallationIdViDu48291032,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppButton(
                        label: AppStrings.workspacesTaiDanhSach,
                        size: AppButtonSize.md,
                        isLoading: ghState.isBusy,
                        onPressed: () => ghVm.loadAvailableForInstallation(
                          workspaceId: workspace.id,
                          installationId: installCtrl.text,
                        ),
                      ),
                    ],
                  ),
                  if (ghState.failure != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      ghState.failure!.message,
                      style: AppTypography.bodyS.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                  if (ghState.availableRepos.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      AppStrings.workspacesChonRepositoryDeKetNoi,
                      style: AppTypography.labelM,
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: ghState.availableRepos.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (ctx, idx) {
                          final repo = ghState.availableRepos[idx];
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.canvasWarm,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.warmDivider),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    repo.fullName,
                                    style: AppTypography.labelM,
                                  ),
                                ),
                                AppButton(
                                  label: AppStrings.workspacesKetNoi,
                                  size: AppButtonSize.sm,
                                  onPressed: () async {
                                    final ok = await ghVm.connectRepository(
                                      workspaceId: workspace.id,
                                      githubId: repo.githubId,
                                      installationId: repo.installationId,
                                      expectedWorkspaceVersion:
                                          workspace.version,
                                    );
                                    if (ok && dialogCtx.mounted) {
                                      Navigator.of(dialogCtx).pop();
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              AppButton(
                label: AppStrings.commonClose,
                variant: AppButtonVariant.outline,
                onPressed: () => Navigator.of(dialogCtx).pop(),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showOneTimeInviteTokenDialog(CreatedInvitation created) async {
    final link =
        '${Uri.base.origin}${AppRoutes.acceptInvitation}#token=${Uri.encodeComponent(created.oneTimeToken)}';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          AppStrings.workspacesDaTaoLoiMoiMotLan,
          style: AppTypography.h3,
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.workspacesLuuYBaoMatTokenLoiMoi(
                  created.invitation.email,
                ),
                style: AppTypography.bodyS.copyWith(color: AppColors.amberText),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.canvasWarm,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.warmDivider),
                ),
                child: SelectableText(link, style: AppTypography.bodyS),
              ),
            ],
          ),
        ),
        actions: [
          AppButton(
            label: AppStrings.workspacesSaoChepLienKet,
            svgIcon: PlannerAssets.iconLink2,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: link));
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(AppStrings.workspacesDaSaoChepLienKetLoiMoi),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final space = ref.watch(activeWorkspaceProvider(widget.workspaceId));
    final owner =
        ref.watch(sessionProvider).session?.ownsWorkspace(widget.workspaceId) ??
        false;
    return space.when(
      loading: () =>
          const AppLoadingView(message: AppStrings.workspacesDangTaiWorkspace),
      error: (e, _) => AppErrorView(
        failure: e is Failure
            ? e
            : const Failure(
                FailureCodes.loadFailed,
                AppStrings.workspacesKhongTaiDuocWorkspace,
              ),
        onRetry: () =>
            ref.invalidate(activeWorkspaceProvider(widget.workspaceId)),
      ),
      data: (workspace) {
        final membersData = ref.watch(
          workspaceMembersProvider(widget.workspaceId),
        );
        final invitesData = ref.watch(
          workspaceInvitationsProvider(widget.workspaceId),
        );
        final reposData = ref.watch(connectedReposProvider(widget.workspaceId));
        final members = membersData.value ?? const <WorkspaceMember>[],
            invites = invitesData.value ?? const <Invitation>[];
        final joinCode = ref
            .watch(workspaceJoinCodeProvider(widget.workspaceId))
            .value;
        final repos =
            reposData.value ??
            workspace.repositories
                .map(
                  (r) => ConnectedRepository(
                    githubId: r.githubId,
                    fullName: r.fullName,
                    installationId: r.installationId,
                  ),
                )
                .toList();
        if (_tab == WorkspaceManagementTab.generalAndSecurity) {
          return WorkspaceGeneralView(
            workspace: workspace,
            memberCount: members.length,
            security: _buildGeneralAndSecuritySection(
              workspace,
              members,
              joinCode,
              owner,
            ),
          );
        }
        final isMembers =
            _tab == WorkspaceManagementTab.members ||
            _tab == WorkspaceManagementTab.joinAndInvites;
        return LayoutBuilder(
          builder: (_, box) => ListView(
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
            ),
            children: [
              Text(
                isMembers
                    ? AppStrings.appThanhVienQuyen
                    : AppStrings.workspacesGithubRepositories,
                style: AppTypography.h3,
              ),
              const SizedBox(height: 16),
              WorkspaceSettingsTabs(
                workspace: workspace.id,
                selected: isMembers ? 'members' : 'repositories',
              ),
              const SizedBox(height: 24),
              if (isMembers) ...[
                if (membersData.isLoading) const LinearProgressIndicator(),
                if (membersData.hasError)
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(workspaceMembersProvider(workspace.id)),
                    child: const Text(AppStrings.workspacesTaiLaiThanhVien),
                  ),
                _buildMembersSection(workspace, members, invites, owner),
                const SizedBox(height: 24),
                ExpansionTile(
                  title: const Text(AppStrings.workspacesMaThamGiaWorkspace),
                  children: [_buildJoinCodeCard(workspace, joinCode, owner)],
                ),
              ] else ...[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    Text(
                      AppStrings.workspacesRepositoryDuocLienKet(repos.length),
                      style: AppTypography.bodyS,
                    ),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        AppButton(
                          label: AppStrings.workspacesDongBoTatCa,
                          variant: AppButtonVariant.outline,
                          onPressed: () => ref.invalidate(
                            connectedReposProvider(workspace.id),
                          ),
                        ),
                        if (owner)
                          AppButton(
                            label: AppStrings.workspacesKetNoiRepository,
                            onPressed: () => _showConnectRepoDialog(workspace),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (reposData.isLoading) const LinearProgressIndicator(),
                if (reposData.hasError)
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(connectedReposProvider(workspace.id)),
                    child: const Text(AppStrings.workspacesTaiLaiRepositories),
                  ),
                _buildRepositoriesSection(
                  workspace,
                  repos,
                  owner,
                  box.maxWidth,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _showInviteDialog(Workspace workspace) async {
    _inviteEmailCtrl.clear();
    await showDialog<void>(
      context: context,
      builder: (ctx) => Consumer(
        builder: (_, ref, _) {
          final action = ref.watch(workspaceViewModelProvider);
          return AlertDialog(
            title: const Text(AppStrings.workspacesMoiThanhVien),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      AppStrings.workspacesGuiLoiMoiThamGiaWorkspaceBang,
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _inviteEmailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: AppStrings.workspacesEmail,
                        hintText: AppStrings.workspacesTenCongtyCom,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const TextField(
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: AppStrings.workspacesVaiTro,
                        hintText: AppStrings.commonMember,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(AppStrings.workspacesThanhVienCoTheXemCongViec),
                    if (action.failure != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          action.failure!.message,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: action.isBusy ? null : () => Navigator.pop(ctx),
                child: const Text(AppStrings.commonCancel),
              ),
              AppButton(
                label: AppStrings.workspacesGuiLoiMoi,
                isLoading: action.isBusy,
                onPressed: () async {
                  final created = await ref
                      .read(workspaceViewModelProvider.notifier)
                      .inviteMember(
                        workspaceId: workspace.id,
                        email: _inviteEmailCtrl.text.trim(),
                      );
                  if (created != null && ctx.mounted) {
                    Navigator.pop(ctx);
                    await _showOneTimeInviteTokenDialog(created);
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRepositoriesSection(
    Workspace workspace,
    List<ConnectedRepository> repos,
    bool isOwner,
    double maxWidth,
  ) {
    if (repos.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.warmDivider),
        ),
        child: Column(
          children: [
            const PlannerSvgIcon(
              PlannerAssets.iconGithub,
              size: 32,
              color: AppColors.slateCharcoal,
            ),
            const SizedBox(height: 12),
            Text(
              AppStrings.workspacesChuaCoGithubRepositoryNaoDuocKet,
              style: AppTypography.h4,
            ),
            const SizedBox(height: 6),
            Text(
              isOwner
                  ? AppStrings.workspacesKetNoiKhoMaNguonGithubDe
                  : AppStrings.workspacesChiWorkspaceOwnerWoMoiCoQuyen,
              textAlign: TextAlign.center,
              style: AppTypography.bodyS,
            ),
            if (isOwner) ...[
              const SizedBox(height: 16),
              AppButton(
                label: AppStrings.workspacesKetNoiRepoMoi,
                svgIcon: PlannerAssets.iconPlus,
                onPressed: () => _showConnectRepoDialog(workspace),
              ),
            ],
          ],
        ),
      );
    }

    final cardWidth = double.infinity;

    return Wrap(
      spacing: 20,
      runSpacing: 20,
      children: [
        for (final repo in repos)
          SizedBox(
            width: cardWidth,
            child: _RepoCard(
              repo: repo,
              isOwner: isOwner,
              onRefresh: () =>
                  ref.invalidate(connectedReposProvider(workspace.id)),
              onUnlink: () async {
                final ok = await showAppConfirmDialog(
                  context,
                  title: AppStrings.workspacesNgatKetNoi(repo.fullName),
                  message: AppStrings.workspacesCacBanNopCuVanGiuLich,
                  confirmLabel: AppStrings.workspacesNgatKetNoi2,
                  destructive: true,
                );
                if (!ok) return;
                await ref
                    .read(githubIntegrationViewModelProvider.notifier)
                    .unlinkRepository(
                      workspaceId: workspace.id,
                      githubId: repo.githubId,
                      expectedWorkspaceVersion: workspace.version,
                    );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildMembersSection(
    Workspace workspace,
    List<WorkspaceMember> members,
    List<Invitation> invites,
    bool owner,
  ) {
    final current = ref.watch(sessionProvider).session?.id;
    Future<void> remove(WorkspaceMember member) async {
      final ok = await showAppConfirmDialog(
        context,
        title: AppStrings.workspacesXoaKhoiWorkspace(member.displayName),
        message: AppStrings.workspacesThanhVienSeMatQuyenTruyCap,
        confirmLabel: AppStrings.workspacesXoaThanhVien,
        destructive: true,
      );
      if (ok) {
        await ref
            .read(workspaceViewModelProvider.notifier)
            .removeMember(workspaceId: workspace.id, userId: member.id);
      }
    }

    Widget actions(WorkspaceMember member) =>
        owner && member.id != current && member.role != 'owner'
        ? PopupMenuButton<String>(
            tooltip: AppStrings.workspacesThaoTacThanhVien,
            icon: const PlannerSvgIcon(
              PlannerAssets.iconMoreHorizontal,
              size: 18,
            ),
            onSelected: (value) async {
              if (value == 'remove') {
                await remove(member);
              } else {
                final ok = await showAppConfirmDialog(
                  context,
                  title: AppStrings.workspacesChuyenQuyenOwnerCho(
                    member.displayName,
                  ),
                  message: AppStrings.workspacesBanSeTroThanhMemberSauKhi,
                  confirmLabel: AppStrings.workspacesChuyenQuyen,
                );
                if (ok) {
                  await ref
                      .read(workspaceViewModelProvider.notifier)
                      .transferOwnership(
                        workspace: workspace,
                        newOwnerId: member.id,
                      );
                }
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'remove',
                child: Text(AppStrings.workspacesXoaKhoiWorkspace2),
              ),
              const PopupMenuItem(
                value: 'owner',
                child: Text(AppStrings.workspacesChuyenQuyenOwner),
              ),
            ],
          )
        : const SizedBox(width: 48);
    Widget role(WorkspaceMember member) => AppPillBadge(
      label: member.role == 'owner' || member.id == current && owner
          ? AppStrings.commonOwner
          : AppStrings.commonMember,
      backgroundColor: member.role == 'owner' || member.id == current && owner
          ? AppColors.tealBadgeBg
          : AppColors.canvasWarm,
      foregroundColor: AppColors.tealDeep,
    );
    Widget identity(WorkspaceMember member) => Row(
      children: [
        AppAvatar(label: member.displayName, size: 32),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${member.displayName}${member.id == current ? AppStrings.workspacesBan2 : ""}',
                style: AppTypography.labelM,
              ),
              const SizedBox(height: 6),
              Text(
                member.email,
                style: AppTypography.bodyS,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
    final failure = ref.watch(workspaceViewModelProvider).failure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            Text(
              AppStrings.workspacesThanhVienLoiMoiDangCho(
                members.length,
                invites
                    .where((i) => i.status == InvitationStatus.pending)
                    .length,
              ),
              style: AppTypography.bodyS,
            ),
            if (owner)
              AppButton(
                label: AppStrings.workspacesMoiThanhVien,
                onPressed: () => _showInviteDialog(workspace),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (failure != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              failure.message,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        LayoutBuilder(
          builder: (_, box) => Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.warmBorder),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                if (box.maxWidth >= 800)
                  Container(
                    padding: const EdgeInsets.all(12),
                    color: AppColors.canvasWarm,
                    child: const Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(AppStrings.graphThanhVien),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(AppStrings.workspacesVaiTro),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(AppStrings.graphTrangThai),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(AppStrings.workspacesNgayThamGia),
                        ),
                        SizedBox(width: 48),
                      ],
                    ),
                  ),
                for (final member in members)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: box.maxWidth < 800
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              identity(member),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 12,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  role(member),
                                  const Text(AppStrings.workspacesHoatDong),
                                  actions(member),
                                ],
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(flex: 4, child: identity(member)),
                              Expanded(
                                flex: 2,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: role(member),
                                ),
                              ),
                              const Expanded(
                                flex: 2,
                                child: Text(AppStrings.workspacesHoatDong),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  member.joinedAt == null
                                      ? AppStrings.commonUnavailable
                                      : DateTimeFormatter.dayMonthYear(
                                          member.joinedAt!,
                                        ),
                                  style: AppTypography.bodyS,
                                ),
                              ),
                              actions(member),
                            ],
                          ),
                  ),
              ],
            ),
          ),
        ),
        if (invites.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(AppStrings.workspacesLoiMoiDangCho, style: AppTypography.h4),
          const SizedBox(height: 12),
          for (final invite in invites)
            if (invite.status == InvitationStatus.pending)
              ListTile(
                title: Text(invite.email),
                subtitle: Text(
                  AppStrings.workspacesHetHan(
                    DateTimeFormatter.dayMonthYear(invite.expiresAt),
                  ),
                ),
                trailing: owner
                    ? TextButton(
                        onPressed: () => ref
                            .read(workspaceViewModelProvider.notifier)
                            .revokeInvitation(
                              workspaceId: workspace.id,
                              invitationId: invite.id,
                            ),
                        child: const Text(AppStrings.workspacesThuHoi),
                      )
                    : null,
              ),
        ],
      ],
    );
  }

  Widget _buildJoinCodeCard(
    Workspace workspace,
    JoinCodeInfo? joinCodeInfo,
    bool isOwner,
  ) {
    if (!isOwner) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.warmDivider),
        ),
        child: Text(
          AppStrings.workspacesChiWorkspaceOwnerWoMoiCoQuyen2,
          style: AppTypography.bodyS,
        ),
      );
    }

    final code = joinCodeInfo?.joinCode ?? workspace.joinCode;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warmDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.workspacesMaThamGiaNhanhWorkspaceJoinCode,
            style: AppTypography.h4,
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.workspacesLuuYXoayMaMoiHoacTat,
            style: AppTypography.bodyS,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.creamSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.butterYellow),
                ),
                child: SelectableText(
                  code ?? AppStrings.workspacesDangTatChuaCoMaHoatDong,
                  style: AppTypography.h4.copyWith(
                    letterSpacing: code != null ? 1.5 : 0,
                    color: AppColors.amberStrong,
                  ),
                ),
              ),
              if (code != null)
                AppButton(
                  label: AppStrings.workspacesSaoChepMa,
                  variant: AppButtonVariant.outline,
                  size: AppButtonSize.sm,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(AppStrings.workspacesDaSaoChepJoinCode),
                      ),
                    );
                  },
                ),
              AppButton(
                label: AppStrings.workspacesXoayMaMoiRotate,
                size: AppButtonSize.sm,
                svgIcon: PlannerAssets.iconRefreshCw,
                onPressed: () => ref
                    .read(workspaceViewModelProvider.notifier)
                    .rotateJoinCode(workspace),
              ),
              if (code != null)
                AppButton(
                  label: AppStrings.workspacesTatMaJoin,
                  variant: AppButtonVariant.softDanger,
                  size: AppButtonSize.sm,
                  onPressed: () => ref
                      .read(workspaceViewModelProvider.notifier)
                      .clearJoinCode(workspace),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGeneralAndSecuritySection(
    Workspace workspace,
    List<WorkspaceMember> members,
    JoinCodeInfo? joinCodeInfo,
    bool isOwner,
  ) {
    final currentUserId = ref.watch(sessionProvider).session?.id;
    final otherMembers = members
        .where((m) => m.id != currentUserId)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isOwner) ...[
          _buildJoinCodeCard(workspace, joinCodeInfo, isOwner),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.butterYellow),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.workspacesChuyenNhuongQuyenSoHuuTransferOwnership,
                  style: AppTypography.h4,
                ),
                const SizedBox(height: 4),
                Text(
                  AppStrings.workspacesWorkspaceOwnerBatBuocChuyenQuyenSo,
                  style: AppTypography.bodyS,
                ),
                const SizedBox(height: 12),
                if (otherMembers.isEmpty)
                  Text(
                    AppStrings.workspacesHienChuaCoThanhVienNaoKhac,
                    style: AppTypography.bodyS,
                  )
                else
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      for (final candidate in otherMembers)
                        AppButton(
                          label: AppStrings.workspacesChuyenWoCho(
                            candidate.displayName,
                          ),
                          variant: AppButtonVariant.outline,
                          size: AppButtonSize.sm,
                          onPressed: () async {
                            final ok = await showAppConfirmDialog(
                              context,
                              title: AppStrings.workspacesChuyenQuyenOwnerCho(
                                candidate.displayName,
                              ),
                              message: AppStrings
                                  .workspacesSauKhiChuyenNhuongBanSeTro,
                              confirmLabel: AppStrings.workspacesChuyenQuyen,
                              destructive: true,
                            );
                            if (!ok) return;
                            await ref
                                .read(workspaceViewModelProvider.notifier)
                                .transferOwnership(
                                  workspace: workspace,
                                  newOwnerId: candidate.id,
                                );
                          },
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Leave Workspace card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.coralBadgeBg, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.workspacesRoiKhoiWorkspace,
                style: AppTypography.h4.copyWith(color: AppColors.coralDark),
              ),
              const SizedBox(height: 4),
              Text(
                isOwner
                    ? AppStrings.workspacesBanDangLaWorkspaceOwnerNenHe
                    : AppStrings.workspacesKhiRoiKhoiWorkspaceBanSeMat,
                style: AppTypography.bodyS,
              ),
              const SizedBox(height: 14),
              AppButton(
                label: AppStrings.workspacesRoiKhoiWorkspaceNay,
                variant: AppButtonVariant.secondaryCoral,
                onPressed: () async {
                  final ok = await showAppConfirmDialog(
                    context,
                    title: AppStrings.workspacesRoiKhoi(workspace.name),
                    message: AppStrings.workspacesXacNhanRoiKhoiKhongGianLam,
                    confirmLabel: AppStrings.workspacesRoiKhoi2,
                    destructive: true,
                  );
                  if (!ok) return;
                  final left = await ref
                      .read(workspaceViewModelProvider.notifier)
                      .leaveWorkspace(workspace.id);
                  if (left && mounted) {
                    context.go(AppRoutes.workspaces);
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RepoCard extends StatelessWidget {
  const _RepoCard({
    required this.repo,
    required this.isOwner,
    required this.onRefresh,
    required this.onUnlink,
  });

  final ConnectedRepository repo;
  final bool isOwner;
  final VoidCallback onRefresh;
  final VoidCallback onUnlink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warmDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.slateCharcoal,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const PlannerSvgIcon(
                  PlannerAssets.iconGithubLight,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  repo.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.h4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            AppStrings.workspacesDaLienKetVoiWorkspaceDeTu,
            style: AppTypography.bodyS,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.canvasWarm,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.warmDivider),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const PlannerSvgIcon(PlannerAssets.iconGitBranch, size: 12),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        AppStrings.workspacesInstallation(repo.installationId),
                        style: AppTypography.labelS,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                AppStrings.workspacesRepoId(repo.githubId),
                style: AppTypography.bodyS.copyWith(fontSize: 11),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              AppButton(
                label: AppStrings.workspacesSyncNgay,
                variant: AppButtonVariant.outline,
                size: AppButtonSize.sm,
                onPressed: onRefresh,
              ),
              if (isOwner) ...[
                const SizedBox(width: 8),
                AppButton(
                  label: AppStrings.workspacesNgatKetNoi2,
                  variant: AppButtonVariant.softDanger,
                  size: AppButtonSize.sm,
                  onPressed: onUnlink,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
