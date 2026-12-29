import 'package:flutter_test/flutter_test.dart';
import 'package:packwise/models/dashboard_summary.dart';

void main() {
  test('empty checklists have zero packing progress', () {
    final summary = DashboardSummary.fromJson({
      'total_trips': 0,
      'total_items': 0,
      'packed_items': 0,
    });

    expect(summary.progress, 0);
    expect(summary.progressPercent, 0);
    expect(summary.itemsToPack, 0);
  });

  test('rejects packed count greater than the checklist total', () {
    expect(
      () => DashboardSummary.fromJson({
        'total_trips': 1,
        'total_items': 1,
        'packed_items': 2,
      }),
      throwsFormatException,
    );
  });
}
