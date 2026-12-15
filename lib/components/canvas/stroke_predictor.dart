import 'package:material_ui/material_ui.dart';

/// Guesses where the pen will be a moment from now, so the stroke being
/// drawn can reach the pen tip instead of trailing behind it.
///
/// Uses the pen's average velocity over the last few milliseconds and
/// extrapolates it in a straight line by [horizon].
class StrokePredictor {
  /// How far ahead to predict: about one and a half frames at 120Hz.
  static const horizon = Duration(milliseconds: 12);

  /// Only samples this recent are used to estimate the velocity,
  /// so the prediction follows curves instead of the overall direction.
  static const window = Duration(milliseconds: 24);

  /// The samples must span at least this long for a stable velocity.
  static const minSpan = Duration(milliseconds: 4);

  /// If no new sample arrives for this long, the pen has probably stopped
  /// and the prediction should be removed.
  static const staleAfter = Duration(milliseconds: 30);

  /// Predictions shorter than this (in page pixels) aren't worth drawing.
  static const minDistance = 0.5;

  final _samples = <({Offset position, Duration time})>[];

  void reset() => _samples.clear();

  /// Records where the pen is at [time] (the input event's timestamp).
  /// Without a timestamp the velocity can't be known, so nothing is predicted.
  void add(Offset position, Duration? time) {
    if (time == null || (_samples.isNotEmpty && time < _samples.last.time)) {
      reset();
      if (time == null) return;
    }
    _samples.add((position: position, time: time));
    _samples.removeWhere((sample) => time - sample.time > window);
  }

  /// Points beyond the last sample where the pen is expected to go,
  /// or an empty list if there's no reliable guess.
  List<Offset> predict() {
    if (_samples.length < 3) return const [];
    final first = _samples.first, last = _samples.last;
    final span = last.time - first.time;
    if (span < minSpan) return const [];

    final travelled = last.position - first.position;
    var step = travelled * (horizon.inMicroseconds / span.inMicroseconds);
    // Never predict further than the pen actually moved in the window,
    // so a burst of jittery samples can't fling the tip away.
    if (step.distance > travelled.distance) step = travelled;
    if (step.distance < minDistance) return const [];

    return [last.position + step / 2, last.position + step];
  }
}
