import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/pages/editor/editor.dart';

void main() {
  const size = Size(100, 140);
  // Pages stacked vertically with a 16px gap; a point is given in each page's
  // own coordinates, so page i's point is the global point shifted up by i * 156.
  List<(Offset, Size)?> around(Offset global, {Set<int> hidden = const {}}) => [
    for (var i = 0; i < 3; i++)
      if (hidden.contains(i)) null else (global - Offset(0, i * 156.0), size),
  ];

  int? pageFor(Offset global, {Set<int> hidden = const {}}) =>
      EditorState.pageForStrokeIndex(around(global, hidden: hidden));

  test('a point on a page picks that page', () {
    expect(pageFor(const Offset(50, 70)), 0);
    expect(pageFor(const Offset(50, 156 + 70)), 1);
    expect(pageFor(const Offset(50, 140)), 0); // bottom edge
  });

  test('a point between pages picks the page below', () {
    expect(pageFor(const Offset(50, 141)), 1);
    expect(pageFor(const Offset(50, 155)), 1);
    expect(pageFor(const Offset(50, 156 + 150)), 2);
  });

  test('a point beside a page picks that page', () {
    expect(pageFor(const Offset(-80, 156 + 70)), 1);
    expect(pageFor(const Offset(400, 2 * 156 + 10)), 2);
  });

  test('points above the first or below the last page pick them', () {
    expect(pageFor(const Offset(50, -500)), 0);
    expect(pageFor(const Offset(50, 5000)), 2);
  });

  test('pages that are not laid out are skipped', () {
    expect(pageFor(const Offset(50, 70), hidden: {0}), 1);
    expect(pageFor(const Offset(50, 5000), hidden: {2}), 1);
    expect(pageFor(const Offset(50, 70), hidden: {0, 1, 2}), null);
  });
}
