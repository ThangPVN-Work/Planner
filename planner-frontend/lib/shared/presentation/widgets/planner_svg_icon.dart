import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// All downloaded Figma vector assets (`assets/icons/*.svg` & `assets/images/*.svg`).
abstract final class PlannerAssets {
  static const mascotPip170 = 'assets/images/mascot_pip_170.svg';
  static const mascotPip76 = 'assets/images/mascot_pip_76.svg';
  static const mascotPip56 = 'assets/images/mascot_pip_56.svg';
  static const mascotPip30 = 'assets/images/mascot_pip_30.svg';

  static const iconGoogle = 'assets/icons/google.svg';
  static const iconZap = 'assets/icons/zap.svg';
  static const iconRocket = 'assets/icons/rocket.svg';
  static const iconBarChart3 = 'assets/icons/bar_chart_3.svg';
  static const iconHome = 'assets/icons/home.svg';
  static const iconLayoutGrid = 'assets/icons/layout_grid.svg';
  static const iconKanban = 'assets/icons/kanban.svg';
  static const iconList = 'assets/icons/list.svg';
  static const iconSearch = 'assets/icons/search.svg';
  static const iconBell = 'assets/icons/bell.svg';
  static const iconSettings = 'assets/icons/settings.svg';
  static const iconFolder = 'assets/icons/folder.svg';
  static const iconLogOut = 'assets/icons/log_out.svg';
  static const iconPlus = 'assets/icons/plus.svg';
  static const iconCheckCircle2 = 'assets/icons/check_circle_2.svg';
  static const iconClock = 'assets/icons/clock.svg';
  static const iconCalendar = 'assets/icons/calendar.svg';
  static const iconFilter = 'assets/icons/filter.svg';
  static const iconSliders = 'assets/icons/sliders.svg';
  static const iconMoreHorizontal = 'assets/icons/more_horizontal.svg';
  static const iconMoreVertical = 'assets/icons/more_vertical.svg';
  static const iconTrash2 = 'assets/icons/trash_2.svg';
  static const iconEdit3 = 'assets/icons/edit_3.svg';
  static const iconPaperclip = 'assets/icons/paperclip.svg';
  static const iconGitPullRequest = 'assets/icons/git_pull_request.svg';
  static const iconGitBranch = 'assets/icons/git_branch.svg';
  static const iconGitCommit = 'assets/icons/git_commit.svg';
  static const iconGithub = 'assets/icons/github.svg';
  static const iconGithubLight = 'assets/icons/github_light.svg';
  static const iconLink2 = 'assets/icons/link_2.svg';
  static const iconExternalLink = 'assets/icons/external_link.svg';
  static const iconUser = 'assets/icons/user.svg';
  static const iconUsers = 'assets/icons/users.svg';
  static const iconUserPlus = 'assets/icons/user_plus.svg';
  static const iconShieldCheck = 'assets/icons/shield_check.svg';
  static const iconAlertTriangle = 'assets/icons/alert_triangle.svg';
  static const iconAlertCircle = 'assets/icons/alert_circle.svg';
  static const iconEye = 'assets/icons/eye.svg';
  static const iconMessageSquare = 'assets/icons/message_square.svg';
  static const iconChevronDown = 'assets/icons/chevron_down.svg';
  static const iconChevronLeft = 'assets/icons/chevron_left.svg';
  static const iconChevronRight = 'assets/icons/chevron_right.svg';
  static const iconCornerDownRight = 'assets/icons/corner_down_right.svg';
  static const iconRefreshCw = 'assets/icons/refresh_cw.svg';
  static const iconMail = 'assets/icons/mail.svg';
  static const iconCheck = 'assets/icons/check.svg';
  static const iconX = 'assets/icons/x.svg';
}

class PlannerSvgIcon extends StatelessWidget {
  const PlannerSvgIcon(
    this.assetPath, {
    super.key,
    this.size = 18,
    this.color,
    this.semanticsLabel,
  });

  final String assetPath;
  final double size;
  final Color? color;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: SvgPicture.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.contain,
          semanticsLabel: semanticsLabel,
          colorFilter: color == null
              ? null
              : ColorFilter.mode(color!, BlendMode.srcIn),
        ),
      ),
    );
  }
}

class PipMascotBadge extends StatelessWidget {
  const PipMascotBadge({
    super.key,
    this.boxSize = 36,
    this.mascotSize = 30,
    this.borderRadius = 10,
  });

  final double boxSize;
  final double mascotSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final asset = mascotSize >= 70
        ? PlannerAssets.mascotPip76
        : mascotSize >= 50
        ? PlannerAssets.mascotPip56
        : PlannerAssets.mascotPip30;
    return Container(
      width: boxSize,
      height: boxSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0D4),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: const Color(0xFFFFF2A8)),
      ),
      child: SvgPicture.asset(
        asset,
        width: mascotSize,
        height: mascotSize,
        fit: BoxFit.contain,
        semanticsLabel: AppStrings.appPlannerPenguinPipMascot,
      ),
    );
  }
}
