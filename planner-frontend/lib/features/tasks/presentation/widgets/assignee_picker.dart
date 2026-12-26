import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../features/workspaces/domain/entities/workspace_member.dart';
import '../../../../shared/presentation/widgets/app_avatar.dart';

class AssigneePicker extends StatelessWidget {
  const AssigneePicker({
    super.key,
    required this.members,
    required this.selectedIds,
    required this.onChanged,
    this.enabled = true,
  });

  final List<WorkspaceMember> members;
  final Set<String> selectedIds;
  final ValueChanged<Set<String>> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) {
      return Text(
        AppStrings.tasksDangTaiDanhSachThanhVienWorkspace,
        style: AppTypography.bodyS,
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < members.length; i++)
          FilterChip(
            selected: selectedIds.contains(members[i].id),
            onSelected: !enabled
                ? null
                : (checked) {
                    final next = {...selectedIds};
                    if (checked) {
                      next.add(members[i].id);
                    } else {
                      next.remove(members[i].id);
                    }
                    onChanged(next);
                  },
            avatar: AppAvatar(
              label: members[i].displayName,
              size: 20,
              colorIndex: i,
            ),
            selectedColor: AppColors.tealBadgeBg,
            checkmarkColor: AppColors.tealDeep,
            label: Text(
              members[i].displayName,
              style: AppTypography.labelS.copyWith(
                fontSize: 12,
                color: AppColors.slateCharcoal,
              ),
            ),
          ),
      ],
    );
  }
}
