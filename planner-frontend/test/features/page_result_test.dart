import 'package:flutter_test/flutter_test.dart';
import 'package:planner_frontend/core/error/result.dart';
import 'package:planner_frontend/shared/domain/models/page_result.dart';

void main() {
  test(
    'workspace totals and filters include tasks after the first 100',
    () async {
      final calls = <String?>[];
      final result = await collectPages<int>((cursor) async {
        calls.add(cursor);
        return Success(
          PageResult(
            items: cursor == null ? List.generate(100, (i) => i) : [100],
            nextCursor: cursor == null ? 'next' : null,
          ),
        );
      }, active: () => true);
      expect(calls, [null, 'next']);
      expect(result.valueOrNull!.items, List.generate(101, (i) => i));
      expect(result.valueOrNull!.hasMore, isFalse);
    },
  );

  test('a repeated cursor fails without an unbounded loop', () async {
    final result = await collectPages<int>(
      (_) async => Success(PageResult(items: [1], nextCursor: 'same')),
      active: () => true,
    );
    expect(result.failureOrNull?.code, 'DUPLICATE_CURSOR');
  });
}
