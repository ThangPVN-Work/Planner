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
          _MemberSelectPill(
            member: members[i],
            colorIndex: i,
            selected: selectedIds.contains(members[i].id),
            enabled: enabled,
            onTap: () {
              final next = {...selectedIds};
              if (next.contains(members[i].id)) {
                next.remove(members[i].id);
              } else {
                next.add(members[i].id);
              }
              onChanged(next);
            },
          ),
      ],
    );
  }
}

final class _MemberSelectPill extends StatelessWidget {
  const _MemberSelectPill({
    required this.member,
    required this.colorIndex,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final WorkspaceMember member;
  final int colorIndex;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.tealBadgeBg : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.tealPrimary : AppColors.warmBorder,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppAvatar(
              label: member.displayName,
              size: 24,
              colorIndex: colorIndex,
            ),
            const SizedBox(width: 8),
            Text(
              member.displayName,
              style: AppTypography.labelS.copyWith(
                fontSize: 12,
                color: selected ? AppColors.tealDeep : AppColors.slateCharcoal,
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.check_rounded,
                size: 15,
                color: AppColors.tealDeep,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
