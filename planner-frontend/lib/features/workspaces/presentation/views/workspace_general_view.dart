import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../view_models/workspace_edit_view_model.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/planner_page.dart';
import '../../domain/entities/workspace.dart';

class WorkspaceGeneralView extends ConsumerStatefulWidget {
  const WorkspaceGeneralView({
    super.key,
    required this.workspace,
    required this.memberCount,
    required this.security,
  });
  final Workspace workspace;
  final int memberCount;
  final Widget security;
  @override
  ConsumerState<WorkspaceGeneralView> createState() => _GeneralState();
}

class _GeneralState extends ConsumerState<WorkspaceGeneralView> {
  late final name = TextEditingController(text: widget.workspace.name),
      description = TextEditingController(text: widget.workspace.description);
  late int starts = widget.workspace.weekStartsOn;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (name.text.trim().isEmpty || name.text.trim().length > 100) {
      setState(() => error = AppStrings.workspacesTenWorkspacePhaiTu1Den100);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final result = await ref
        .read(workspaceEditViewModelProvider)
        .save(
          workspace: widget.workspace,
          name: name.text.trim(),
          description: description.text,
          weekStartsOn: starts,
        );
    if (!mounted) return;
    setState(() {
      busy = false;
      error = result.failureOrNull?.message;
    });
    if (result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.workspacesDaLuuCaiDatWorkspace),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final space = widget.workspace;
    final owner =
        ref.watch(sessionProvider).session?.ownsWorkspace(space.id) ?? false;
    return ListView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 16 : 24),
      children: [
        Text(AppStrings.workspacesCaiDatWorkspace, style: AppTypography.h3),
        const SizedBox(height: 16),
        WorkspaceSettingsTabs(workspace: space.id, selected: 'general'),
        const SizedBox(height: 16),
        PlannerColumns(
          main: PlannerPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.workspacesThongTinChung,
                  style: AppTypography.h3,
                ),
                const SizedBox(height: 24),
                plannerField(
                  AppStrings.workspacesTenWorkspace,
                  TextField(
                    controller: name,
                    readOnly: !owner,
                    maxLength: 100,
                    decoration: const InputDecoration(counterText: ''),
                  ),
                ),
                plannerField(
                  AppStrings.taskReviewsMoTa,
                  TextField(
                    controller: description,
                    readOnly: !owner,
                    maxLines: 3,
                    maxLength: 2000,
                    decoration: const InputDecoration(counterText: ''),
                  ),
                ),
                plannerField(
                  AppStrings.workspacesMuiGio,
                  const TextField(
                    readOnly: true,
                    decoration: InputDecoration(
                      hintText: AppStrings.workspacesAsiaHoChiMinhUtc7,
                    ),
                  ),
                ),
                Text(
                  AppStrings.workspacesNgayBatDauTuan,
                  style: AppTypography.bodyS,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final item in {
                      1: AppStrings.workspacesThuHai,
                      0: AppStrings.workspacesChuNhat,
                    }.entries)
                      ChoiceChip(
                        label: Text(item.value),
                        selected: starts == item.key,
                        onSelected: owner
                            ? (_) => setState(() => starts = item.key)
                            : null,
                      ),
                  ],
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      error!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
                const SizedBox(height: 20),
                if (owner)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppButton(
                      label: AppStrings.commonSaveChanges,
                      isLoading: busy,
                      onPressed: save,
                    ),
                  ),
              ],
            ),
          ),
          side: PlannerPanel(
            muted: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.workspacesQuyTrinhHoanThanh,
                  style: AppTypography.h4,
                ),
                const SizedBox(height: 24),
                for (final line in [
                  AppStrings.workspaces1ThanhVienCapNhatTienDo,
                  AppStrings.workspaces2Dat100VaThemMinhChung,
                  AppStrings.workspaces3NopReviewChoWorkspaceOwner,
                  AppStrings.workspaces4OwnerDuyetDeChuyenDone,
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Text(line),
                  ),
                const SizedBox(height: 4),
                Chip(
                  label: Text(
                    owner
                        ? AppStrings.workspacesBanLaWorkspaceOwner
                        : AppStrings.workspacesBanLaWorkspaceMember,
                  ),
                  backgroundColor: AppColors.tealBadgeBg,
                ),
                const SizedBox(height: 16),
                Text(
                  AppStrings.appThanhVien2(widget.memberCount),
                  style: AppTypography.bodyS,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        ExpansionTile(
          title: const Text(AppStrings.workspacesMaThamGiaVaQuyenSoHuu),
          children: [widget.security],
        ),
      ],
    );
  }
}
