import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../view_models/user_admin_view_model.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/layout/content_constraints.dart';
import '../../../../shared/presentation/widgets/app_badge.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../../auth/domain/entities/planner_session.dart';

class UserAdminView extends ConsumerStatefulWidget {
  const UserAdminView({super.key});

  @override
  ConsumerState<UserAdminView> createState() => _UserAdminViewState();
}

class _UserAdminViewState extends ConsumerState<UserAdminView> {
  final _userIdController = TextEditingController();
  AccountStatus _selectedStatus = AccountStatus.suspended;

  @override
  void dispose() {
    _userIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(userAdminViewModelProvider);
    final vm = ref.read(userAdminViewModelProvider.notifier);

    return SingleChildScrollView(
      child: ContentConstraints(
        maxWidth: 880,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.adminQuanTriTaiKhoanHeThong,
              style: AppTypography.h2,
            ),
            const SizedBox(height: 4),
            Text(
              AppStrings.adminDanhRiengChoSystemAdminVaiTro,
              style: AppTypography.bodyS,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.butterSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.butterYellow),
              ),
              child: Row(
                children: [
                  const PlannerSvgIcon(
                    PlannerAssets.iconShieldCheck,
                    size: 18,
                    color: AppColors.amberStrong,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppStrings.adminTrangThaiHopDongApiBackendEndpoint,
                      style: AppTypography.bodyS.copyWith(
                        color: AppColors.amberText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.warmDivider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.adminCapNhatTrangThaiNguoiDung,
                    style: AppTypography.h4,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.adminMongoUserId24CharObjectid,
                    style: AppTypography.labelM,
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _userIdController,
                    decoration: const InputDecoration(
                      hintText: AppStrings.adminViDu674000000000000000000002,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.adminTrangThaiMoi,
                    style: AppTypography.labelM,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<AccountStatus>(
                    segments: const [
                      ButtonSegment(
                        value: AccountStatus.active,
                        label: Text(AppStrings.adminActiveHoatDong),
                      ),
                      ButtonSegment(
                        value: AccountStatus.suspended,
                        label: Text(AppStrings.adminSuspendedTamNgung),
                      ),
                    ],
                    selected: {_selectedStatus},
                    onSelectionChanged: (next) =>
                        setState(() => _selectedStatus = next.first),
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    label: AppStrings.adminApDungTrangThai,
                    svgIcon: PlannerAssets.iconShieldCheck,
                    isLoading: state.isSubmitting,
                    onPressed: () => vm.updateStatus(
                      userId: _userIdController.text,
                      status: _selectedStatus,
                    ),
                  ),
                  if (state.failure != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      state.failure!.message,
                      style: AppTypography.bodyS.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                  if (state.lastUpdatedUser != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.tealSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.tealPrimary),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppStrings.adminDaCapNhat(
                                state.lastUpdatedUser!.displayName,
                                state.lastUpdatedUser!.email,
                              ),
                              style: AppTypography.labelM,
                            ),
                          ),
                          AppPillBadge(
                            label: state.lastUpdatedUser!.status.apiValue
                                .toUpperCase(),
                            backgroundColor:
                                state.lastUpdatedUser!.status ==
                                    AccountStatus.active
                                ? AppColors.successSoft
                                : AppColors.dangerSoft,
                            foregroundColor:
                                state.lastUpdatedUser!.status ==
                                    AccountStatus.active
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
