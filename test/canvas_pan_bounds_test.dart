import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/canvas_gesture_detector.dart';

void main() {
  const width = 400.0;
  Offset adjust(double scale, double x, [double y = -100]) =>
      CanvasGestureDetector.boundsAdjustment(
        scale: scale,
        translation: Offset(x, y),
        width: width,
      );

  test('zoomed out, pages are centred horizontally', () {
    // at 0.5x the 200px wide pages should start 100px in
    expect(adjust(0.5, 0), const Offset(100, 0));
    expect(adjust(0.5, 300), const Offset(-200, 0));
  });

  test('at 1x, pages can pan half a screen past either edge', () {
    expect(adjust(1, 0), Offset.zero);
    expect(adjust(1, 200), Offset.zero); // left edge of the page at mid-screen
    expect(
      adjust(1, -200),
      Offset.zero,
    ); // right edge of the page at mid-screen
    expect(adjust(1, 250), const Offset(-50, 0));
    expect(adjust(1, -250), const Offset(50, 0));
  });

  test('zoomed in, pages can pan half a screen past either edge', () {
    // at 2x the pages are 800px wide: x ranges over [-400, 0] plus 200 overscroll
    expect(adjust(2, 200), Offset.zero); // left edge of the page at mid-screen
    expect(
      adjust(2, -600),
      Offset.zero,
    ); // right edge of the page at mid-screen
    expect(adjust(2, 250), const Offset(-50, 0));
    expect(adjust(2, -650), const Offset(50, 0));
  });

  test('pages cannot be scrolled above the top of the first page', () {
    expect(adjust(2, 0, 30), const Offset(0, -30));
    expect(adjust(1, 0, 30), const Offset(0, -30));
  });
}
