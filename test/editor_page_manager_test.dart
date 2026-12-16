import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/toolbar/editor_page_manager.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/flavor_config.dart';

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

  testWidgets('opens at a late page without laying out earlier pages', (
    tester,
  ) async {
    FlavorConfig.setup();
    final coreInfo = EditorCoreInfo(filePath: '/page_manager_test')
      ..pages.addAll([for (var i = 0; i < 200; i++) EditorPage()]);
    // The wide test font overflows the page number row; that's not under test.
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.toString().contains('overflowed')) onError?.call(details);
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EditorPageManager(
            coreInfo: coreInfo,
            currentPageIndex: 150,
            redrawAndSave: () {},
            insertPageAfter: (_) {},
            duplicatePage: (_) {},
            clearPage: (_) {},
            deletePage: (_) {},
            transformationController: TransformationController(),
          ),
        ),
      ),
    );
    FlutterError.onError = onError;
    // Known item heights (a varied-extent list) let it jump to page 151
    // directly; a plain list would build all 150 previews before it.
    expect(find.byType(SliverVariedExtentList), findsOneWidget);
    expect(find.text('151 / 200'), findsOneWidget);
    expect(find.text('1 / 200'), findsNothing);
  });
}
