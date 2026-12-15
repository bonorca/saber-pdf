import 'dart:collection';
import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/data/prefs.dart';

/// Shows what the pen and display report, to tune pen support on devices
/// we can't test directly. Strings are English only: it's a debugging tool.
class PenDiagnosticsPage extends StatefulWidget {
  const new({super.key});

  static const channel = MethodChannel('saber_pdf/pen_diagnostics');

  /// How many of [timestamps] (oldest first) fall within one second of [now],
  /// dropping older ones from the queue.
  @visibleForTesting
  static int countInLastSecond(Queue<Duration> timestamps, Duration now) {
    while (timestamps.isNotEmpty &&
        now - timestamps.first > const Duration(seconds: 1)) {
      timestamps.removeFirst();
    }
    return timestamps.length;
  }

  @override
  State<PenDiagnosticsPage> createState() => _PenDiagnosticsPageState();
}

class _PenDiagnosticsPageState extends State<PenDiagnosticsPage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _frames = Queue<Duration>();
  var _fps = 0;

  final _events = Queue<Duration>();
  var _eventsPerSecond = 0;
  PointerEvent? _lastEvent;

  Map<Object?, Object?>? _displayInfo;
  List<Map<Object?, Object?>> _devices = const [];
  var _vibrateResult = '';

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _frames.addLast(elapsed);
      final fps = PenDiagnosticsPage.countInLastSecond(_frames, elapsed);
      if (fps != _fps) setState(() => _fps = fps);
    })..start();
    _loadNativeInfo();
  }

  Future<void> _loadNativeInfo() async {
    if (!Platform.isAndroid) return;
    final displayInfo = await PenDiagnosticsPage.channel
        .invokeMapMethod<Object?, Object?>('displayInfo');
    final devices = await PenDiagnosticsPage.channel
        .invokeListMethod<Map<Object?, Object?>>('inputDevices');
    if (!mounted) return;
    setState(() {
      _displayInfo = displayInfo;
      _devices = devices ?? const [];
    });
  }

  Future<void> _vibrate(Object? deviceId) async {
    final result = await PenDiagnosticsPage.channel.invokeMethod<String>(
      'vibrate',
      {'deviceId': deviceId},
    );
    if (mounted) setState(() => _vibrateResult = '$deviceId: $result');
  }

  void _onPointer(PointerEvent event) {
    _events.addLast(event.timeStamp);
    setState(() {
      _lastEvent = event;
      _eventsPerSecond = PenDiagnosticsPage.countInLastSecond(
        _events,
        event.timeStamp,
      );
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = _lastEvent;
    final lines = <String>[
      'App frame rate: $_fps fps',
      if (_displayInfo != null) ...[
        'Display refresh rate: ${_displayInfo!['refreshRate']} Hz',
        'Supported: ${_displayInfo!['supportedRefreshRates']}',
      ],
      '',
      'Pointer events per second: $_eventsPerSecond',
      if (e == null)
        'Draw in the box below with the pen.'
      else ...[
        'Kind: ${e.kind.name}  (device ${e.device})',
        'Pressure: ${e.pressure.toStringAsFixed(3)}'
            '  range ${e.pressureMin}..${e.pressureMax}',
        'Buttons: ${e.buttons}',
        'Tilt: ${e.tilt.toStringAsFixed(2)}'
            '  orientation: ${e.orientation.toStringAsFixed(2)}',
        'Distance (hover): ${e.distance.toStringAsFixed(2)}',
      ],
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Pen diagnostics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListenableBuilder(
            listenable: stows.editorStrokePrediction,
            builder: (context, _) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Stroke prediction'),
              subtitle: const Text(
                'Draws the stroke slightly ahead of the pen to hide latency',
              ),
              value: stows.editorStrokePrediction.value,
              onChanged: (value) => stows.editorStrokePrediction.value = value,
            ),
          ),
          SelectableText(lines.join('\n')),
          const SizedBox(height: 12),
          Listener(
            onPointerDown: _onPointer,
            onPointerMove: _onPointer,
            onPointerHover: _onPointer,
            child: Container(
              height: 300,
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              alignment: Alignment.center,
              child: const Text('Draw or hover here'),
            ),
          ),
          const SizedBox(height: 12),
          if (Platform.isAndroid) ...[
            Row(
              children: [
                const Expanded(child: Text('Input devices')),
                TextButton(
                  onPressed: _loadNativeInfo,
                  child: const Text('Refresh'),
                ),
              ],
            ),
            for (final device in _devices)
              ListTile(
                dense: true,
                title: Text('${device['name']} (id ${device['id']})'),
                subtitle: Text(
                  'stylus: ${device['isStylus']}, '
                  'vibrator: ${device['hasVibrator']}, '
                  'vibrator ids: ${device['vibratorIds']}',
                ),
                trailing: TextButton(
                  onPressed: () => _vibrate(device['id']),
                  child: const Text('Vibrate'),
                ),
              ),
            if (_vibrateResult.isNotEmpty) Text(_vibrateResult),
          ],
        ],
      ),
    );
  }
}
