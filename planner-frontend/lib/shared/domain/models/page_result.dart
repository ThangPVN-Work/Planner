import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';

final class PageResult<T> {
  PageResult({required Iterable<T> items, required this.nextCursor})
    : items = List<T>.unmodifiable(items);

  final List<T> items;
  final String? nextCursor;

  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;
}

/// For views that aggregate, filter, or validate against an entire workspace.
Future<Result<PageResult<T>>> collectPages<T>(
  Future<Result<PageResult<T>>> Function(String? cursor) fetch, {
  required bool Function() active,
}) async {
  final seen = <String>{};
  final items = <T>[];
  String? cursor;
  do {
    final response = await fetch(cursor);
    if (response is Failed<PageResult<T>>) return response;
    final page = response.valueOrNull!;
    items.addAll(page.items);
    cursor = page.nextCursor;
    if (!page.hasMore || !active()) break;
    if (!seen.add(cursor!)) {
      return const Failed(
        Failure(
          FailureCodes.duplicateCursor,
          AppStrings.appDuLieuPhanTrangKhongHopLe,
        ),
      );
    }
  } while (true);
  return Success(PageResult(items: items, nextCursor: cursor));
}
