import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/toolbar/editor_page_manager.dart';
import 'package:saber/data/editor/page.dart';

void main() {
  const portrait = EditorPage.defaultSize;
  final wide = EditorPage.normalizePageSize(595 * 1.5, 842);

  test('previews fit within 150x250', () {
    for (final size in [portrait, wide, const Size(50, 50)]) {
      final scale = EditorPageManager.previewScale(size, cupertino: false);
      expect(size.width * scale, lessThanOrEqualTo(150 + 1e-9));
      expect(size.height * scale, lessThanOrEqualTo(250 + 1e-9));
    }
  });

  test('scrollOffsetOf sums the items above the page', () {
    final sizes = [portrait, wide, portrait, wide];
    double height(Size s) => EditorPageManager.itemHeight(s, cupertino: false);

    expect(EditorPageManager.scrollOffsetOf(0, sizes, cupertino: false), 0);
    expect(
      EditorPageManager.scrollOffsetOf(3, sizes, cupertino: false),
      moreOrLessEquals(height(portrait) * 2 + height(wide)),
    );
  });
}
