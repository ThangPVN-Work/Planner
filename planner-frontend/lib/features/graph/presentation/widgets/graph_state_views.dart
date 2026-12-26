import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/failure.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';

final class GraphLegendBar extends StatelessWidget {
  const GraphLegendBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: const [
        _LegendDotItem(
          color: AppColors.tealPrimary,
          label: AppStrings.graphChuDeDangLam,
        ),
        _LegendDotItem(
          color: AppColors.amberStrong,
          label: AppStrings.graphChoDuyet,
        ),
        _LegendDotItem(
          color: AppColors.success,
          label: AppStrings.graphHoanTat,
        ),
        _LegendDotItem(color: AppColors.danger, label: AppStrings.graphQuaHan),
        _LegendLineItem(dashed: false, label: AppStrings.graphThuocGiaoCho),
        _LegendLineItem(dashed: true, label: AppStrings.graphNhacToiMention),
      ],
    );
  }
}

final class _LegendDotItem extends StatelessWidget {
  const _LegendDotItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.bodyS.copyWith(
            fontSize: 12,
            color: AppColors.slateSecondary,
          ),
        ),
      ],
    );
  }
}

final class _LegendLineItem extends StatelessWidget {
  const _LegendLineItem({required this.dashed, required this.label});

  final bool dashed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 18,
          height: 2,
          child: dashed
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(width: 5, height: 2, color: AppColors.slateMuted),
                    Container(width: 5, height: 2, color: AppColors.slateMuted),
                    Container(width: 4, height: 2, color: AppColors.slateMuted),
                  ],
                )
              : Container(color: AppColors.slateMuted),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.bodyS.copyWith(
            fontSize: 12,
            color: AppColors.slateSecondary,
          ),
        ),
      ],
    );
  }
}

final class GraphSkeletonView extends StatelessWidget {
  const GraphSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.canvasWarm,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.coolBorder),
      ),
      padding: const EdgeInsets.all(28),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _SkeletonColumn(count: 2, height: 84)),
          const SizedBox(width: 48),
          Expanded(child: _SkeletonColumn(count: 4, height: 96)),
          const SizedBox(width: 48),
          Expanded(child: _SkeletonColumn(count: 3, height: 80)),
        ],
      ),
    );
  }
}

final class _SkeletonColumn extends StatelessWidget {
  const _SkeletonColumn({required this.count, required this.height});

  final int count;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        children: List.generate(
          count,
          (index) => Container(
            height: height,
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.subtleBorder),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 72,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  width: double.infinity,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  width: 110,
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class GraphEmptyView extends StatelessWidget {
  const GraphEmptyView({
    super.key,
    required this.isFiltered,
    required this.onAction,
  });

  final bool isFiltered;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.coolBorder),
      ),
      padding: const EdgeInsets.all(24),
      child: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.tealSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.hub_outlined,
                    size: 28,
                    color: AppColors.tealDeep,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isFiltered
                      ? AppStrings.graphKhongTimThayLienKetPhuHop
                      : AppStrings.graphChuaCoDuLieuDoThiCong,
                  textAlign: TextAlign.center,
                  style: AppTypography.h3.copyWith(
                    color: AppColors.slateCharcoal,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isFiltered
                      ? AppStrings.graphThuDoiTuKhoaTimKiemHoac
                      : AppStrings.graphHayTaoChuDeVaCongViec,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyS.copyWith(
                    color: AppColors.slateSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: isFiltered
                      ? AppStrings.graphXoaBoLoc
                      : AppStrings.graphTaoCongViecDauTien,
                  leading: Icon(
                    isFiltered
                        ? Icons.filter_alt_off_outlined
                        : Icons.add_rounded,
                    size: 16,
                    color: AppColors.surface,
                  ),
                  onPressed: onAction,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class GraphErrorView extends StatelessWidget {
  const GraphErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = error is Failure
        ? error as Failure
        : Failure(FailureCodes.unknownError, error.toString());

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.coolBorder),
      ),
      child: Center(
        child: SingleChildScrollView(
          child: AppErrorView(
            title: AppStrings.graphKhongTheTaiSoDoWorkspace,
            failure: failure,
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }
}
