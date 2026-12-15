import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/stroke_predictor.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:sbn/has_size.dart';

Duration ms(num value) => Duration(microseconds: (value * 1000).round());

/// Adds samples moving at [velocity] px/ms, one every [interval] ms.
void feed(
  StrokePredictor predictor, {
  required int count,
  Offset start = Offset.zero,
  Offset velocity = const Offset(1, 0),
  double interval = 4,
  double startTime = 0,
}) {
  for (var i = 0; i < count; i++) {
    predictor.add(
      start + velocity * (i * interval),
      ms(startTime + i * interval),
    );
  }
}

void expectOffset(Offset actual, Offset expected) {
  expect(actual.dx, moreOrLessEquals(expected.dx, epsilon: 1e-6));
  expect(actual.dy, moreOrLessEquals(expected.dy, epsilon: 1e-6));
}

Stroke newStroke() => Stroke(
  color: Stroke.defaultColor,
  pressureEnabled: true,
  options: StrokeOptions(size: 4),
  pageIndex: 0,
  page: const HasSize(Size(1000, 1000)),
  toolId: .fountainPen,
);

void main() {
  group('StrokePredictor', () {
    test('needs at least three samples', () {
      final predictor = StrokePredictor();
      expect(predictor.predict(), isEmpty);
      feed(predictor, count: 2);
      expect(predictor.predict(), isEmpty);
      predictor.add(const Offset(8, 0), ms(8));
      expect(predictor.predict(), hasLength(2));
    });

    test('extrapolates steady motion by the horizon', () {
      final predictor = StrokePredictor();
      // 1 px/ms to the right and 0.5 px/ms down
      feed(predictor, count: 6, velocity: const Offset(1, 0.5));
      final last = const Offset(1, 0.5) * 20;
      final predicted = predictor.predict();
      expect(predicted, hasLength(2));
      expectOffset(predicted[0], last + const Offset(6, 3));
      expectOffset(predicted[1], last + const Offset(12, 6));
    });

    test('predicts nothing when the pen is still', () {
      final predictor = StrokePredictor();
      feed(predictor, count: 6, velocity: Offset.zero);
      expect(predictor.predict(), isEmpty);
    });

    test('predicts nothing for sub-pixel movement', () {
      final predictor = StrokePredictor();
      feed(predictor, count: 6, velocity: const Offset(0.01, 0));
      expect(predictor.predict(), isEmpty);
    });

    test('without timestamps, predicts nothing and forgets old samples', () {
      final predictor = StrokePredictor();
      feed(predictor, count: 5);
      predictor.add(const Offset(30, 0), null);
      expect(predictor.predict(), isEmpty);
      // old samples are gone, so two new ones aren't enough
      predictor
        ..add(const Offset(40, 0), ms(40))
        ..add(const Offset(44, 0), ms(44));
      expect(predictor.predict(), isEmpty);
    });

    test('restarts if the clock goes backwards', () {
      final predictor = StrokePredictor();
      feed(predictor, count: 5, startTime: 100);
      predictor.add(const Offset(50, 0), ms(10));
      expect(predictor.predict(), isEmpty);
    });

    test('ignores samples that all arrived at once', () {
      final predictor = StrokePredictor();
      feed(predictor, count: 5, interval: 0.5); // spans 2ms < minSpan
      expect(predictor.predict(), isEmpty);
    });

    test('drops samples older than the window after a pause', () {
      final predictor = StrokePredictor();
      feed(predictor, count: 5); // 0..16ms moving right
      // pen paused, then moves down
      feed(
        predictor,
        count: 3,
        start: const Offset(16, 0),
        velocity: const Offset(0, 1),
        startTime: 100,
      );
      final predicted = predictor.predict();
      expect(predicted, hasLength(2));
      // only the downward samples count
      expect(predicted.last.dx, moreOrLessEquals(16, epsilon: 1e-6));
      expect(predicted.last.dy, greaterThan(8));
    });

    test('follows the recent direction on a curve', () {
      final predictor = StrokePredictor();
      feed(predictor, count: 10); // 0..36ms right
      // then turn down for the whole window
      feed(
        predictor,
        count: 8,
        start: const Offset(40, 0),
        velocity: const Offset(0, 1),
        startTime: 40,
      );
      final direction = predictor.predict().last - const Offset(40, 28);
      expect(direction.dy, greaterThan(0));
      expect(direction.dx.abs(), lessThan(1e-6));
    });

    test('never predicts further than the pen moved in the window', () {
      final predictor = StrokePredictor();
      // three samples over exactly minSpan: extrapolation would be 3x
      feed(predictor, count: 3, interval: 2, velocity: const Offset(5, 0));
      final predicted = predictor.predict();
      expectOffset(predicted.last, const Offset(20, 0) + const Offset(20, 0));
    });
  });

  group('Stroke.predictedPoints', () {
    test('extend the stroke while drawing but are not saved', () {
      final stroke = newStroke();
      for (var x = 0.0; x <= 100; x += 10) {
        stroke.addPoint(Offset(x, 50), 0.5);
      }
      final withoutPrediction = stroke.highQualityPath.getBounds().right;

      stroke.predictedPoints = const [Offset(150, 50), Offset(200, 50)];
      expect(stroke.hasPrediction, isTrue);
      final withPrediction = stroke.highQualityPath.getBounds().right;
      expect(withPrediction, greaterThan(withoutPrediction + 40));

      expect(stroke.length, 11);
      final saved = stroke.toJson()['p'] as List;
      expect(saved, hasLength(11));
    });

    test('are ignored once the stroke is complete', () {
      final stroke = newStroke();
      for (var x = 0.0; x <= 100; x += 10) {
        stroke.addPoint(Offset(x, 50), 0.5);
      }
      stroke.predictedPoints = const [Offset(200, 50)];
      stroke.options.isComplete = true;
      stroke.markPolygonNeedsUpdating();
      expect(stroke.highQualityPath.getBounds().right, lessThan(110));
    });

    test('use the pressure of the last real point', () {
      final stroke = newStroke()
        ..addPoint(Offset.zero, 0.2)
        ..addPoint(const Offset(10, 0), 0.9);
      stroke.predictedPoints = const [Offset(20, 0)];
      // a thick tip means pressure 0.9 was used, not the 0.5 default
      final thick = stroke.highQualityPath.getBounds().height;

      final thin = newStroke()
        ..addPoint(Offset.zero, 0.2)
        ..addPoint(const Offset(10, 0), 0.2);
      thin.predictedPoints = const [Offset(20, 0)];
      expect(thick, greaterThan(thin.highQualityPath.getBounds().height));
    });
  });

  group('Pen', () {
    setUpAll(FlavorConfig.setup);
    final page = EditorPage(size: const Size(1000, 1000));

    Stroke? drawLine(Pen pen) {
      pen.onDragStart(Offset.zero, page, 0, 0.5, time: ms(0));
      for (var i = 1; i <= 6; i++) {
        pen.onDragUpdate(Offset(i * 4.0, 0), 0.5, time: ms(i * 4));
      }
      return Pen.currentStroke;
    }

    tearDown(() {
      Pen.currentStroke = null;
      stows.editorStrokePrediction.value = true;
    });

    test('predicts while drawing and drops it at the end', () {
      final pen = Pen.fountainPen();
      final current = drawLine(pen)!;
      expect(current.hasPrediction, isTrue);

      final finished = pen.onDragEnd()!;
      expect(finished.hasPrediction, isFalse);
      expect(finished.length, 7);
    });

    test('can be turned off', () {
      stows.editorStrokePrediction.value = false;
      expect(drawLine(Pen.fountainPen())!.hasPrediction, isFalse);
    });

    test('clearPrediction removes it once', () {
      drawLine(Pen.fountainPen());
      expect(Pen.clearPrediction(), isTrue);
      expect(Pen.currentStroke!.hasPrediction, isFalse);
      expect(Pen.clearPrediction(), isFalse);
      Pen.currentStroke = null;
      expect(Pen.clearPrediction(), isFalse);
    });

    test('a new stroke does not reuse the previous stroke\'s samples', () {
      final pen = Pen.fountainPen();
      drawLine(pen);
      pen.onDragEnd();
      pen.onDragStart(const Offset(500, 500), page, 0, 0.5, time: ms(1000));
      pen.onDragUpdate(const Offset(504, 500), 0.5, time: ms(1004));
      expect(Pen.currentStroke!.hasPrediction, isFalse);
    });
  });
}
