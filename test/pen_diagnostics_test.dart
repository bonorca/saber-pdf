import 'dart:collection';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/pages/pen_diagnostics.dart';

void main() {
  test('countInLastSecond keeps only the last second of timestamps', () {
    final timestamps = Queue<Duration>.of([
      for (var ms = 0; ms <= 1500; ms += 100) Duration(milliseconds: ms),
    ]);
    // at 1.5s, timestamps from 0.5s to 1.5s remain: 11 of them
    expect(
      PenDiagnosticsPage.countInLastSecond(
        timestamps,
        const Duration(milliseconds: 1500),
      ),
      11,
    );
    expect(timestamps.first, const Duration(milliseconds: 500));
  });

  test('countInLastSecond on an empty queue is 0', () {
    expect(PenDiagnosticsPage.countInLastSecond(Queue(), Duration.zero), 0);
  });
}
