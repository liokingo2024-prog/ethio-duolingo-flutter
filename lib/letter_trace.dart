import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Builds the ink samples used to score a trace. Tests replace this.
typedef LetterMask = Future<List<Offset>> Function(String letter, Size size);

LetterMask letterMaskBuilder = rasterizeLetter;

const String traceFontFamily = 'NotoSansEthiopic';
const Color _traceGreen = Color(0xFF16834B);
const Color _traceDark = Color(0xFF0E5B39);

/// Rasterises [letter] and returns the points inside the glyph.
///
/// The points are in the same coordinate space as the widget, so a stroke that
/// follows the visible letter covers them.
Future<List<Offset>> rasterizeLetter(String letter, Size size) async {
  if (size.isEmpty) return const <Offset>[];
  final TextPainter painter = TextPainter(
    text: TextSpan(
      text: letter,
      style: TextStyle(
        fontFamily: traceFontFamily,
        fontSize: size.shortestSide * 0.72,
        fontWeight: FontWeight.w900,
        color: Colors.black,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  painter.paint(
    canvas,
    Offset(
      (size.width - painter.width) / 2,
      (size.height - painter.height) / 2,
    ),
  );
  final int width = size.width.round().clamp(1, 720);
  final int height = size.height.round().clamp(1, 720);
  final ui.Image image = await recorder.endRecording().toImage(width, height);
  final ByteData? data = await image.toByteData(
    format: ui.ImageByteFormat.rawRgba,
  );
  image.dispose();
  if (data == null) return const <Offset>[];

  final Uint8List bytes = data.buffer.asUint8List();
  final List<Offset> points = <Offset>[];
  const int step = 4;
  final double scaleX = size.width / width;
  final double scaleY = size.height / height;
  for (var y = 0; y < height; y += step) {
    for (var x = 0; x < width; x += step) {
      final int alpha = bytes[(y * width + x) * 4 + 3];
      if (alpha > 110) {
        points.add(Offset(x * scaleX, y * scaleY));
      }
    }
  }
  return points;
}

/// A canvas where the learner draws over a faint letter.
///
/// Progress is the share of the glyph's ink covered by the drawing, so it
/// works for every letter shape without hand-authored stroke data.
class LetterTrace extends StatefulWidget {
  const LetterTrace({
    super.key,
    required this.letter,
    required this.onProgress,
    this.enabled = true,
  });

  final String letter;
  final ValueChanged<double> onProgress;
  final bool enabled;

  @override
  State<LetterTrace> createState() => _LetterTraceState();
}

class _LetterTraceState extends State<LetterTrace> {
  final List<List<Offset>> _strokes = <List<Offset>>[];
  final Set<int> _cells = <int>{};
  List<Offset> _mask = const <Offset>[];
  Size _size = Size.zero;
  Size? _pendingSize;
  bool _loading = true;
  double _progress = 0;
  double _tolerance = 18;
  int _generation = 0;

  int get _inkCount => _mask.isEmpty ? 120 : _mask.length;

  @override
  void didUpdateWidget(LetterTrace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.letter != widget.letter) {
      _restart();
    }
  }

  void _restart() {
    _generation++;
    _strokes.clear();
    _cells.clear();
    _mask = const <Offset>[];
    _progress = 0;
    _loading = true;
    widget.onProgress(0);
    if (!_size.isEmpty) _load(_size);
  }

  void _schedule(Size size) {
    if (size.isEmpty || size == _size || size == _pendingSize) return;
    _pendingSize = size;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingSize = null;
      if (!mounted) return;
      _size = size;
      _load(size);
    });
  }

  Future<void> _load(Size size) async {
    final int generation = ++_generation;
    _tolerance = (size.shortestSide * 0.08).clamp(12.0, 28.0);
    setState(() => _loading = true);
    List<Offset> mask = const <Offset>[];
    try {
      mask = await letterMaskBuilder(widget.letter, size);
    } catch (_) {
      mask = const <Offset>[];
    }
    if (mask.isEmpty) {
      // The first frame can rasterise before the Amharic font is ready.
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted || generation != _generation) return;
      try {
        mask = await letterMaskBuilder(widget.letter, size);
      } catch (_) {
        mask = const <Offset>[];
      }
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _mask = mask;
      _loading = false;
    });
  }

  int _cell(Offset point) {
    final int x = (point.dx / _tolerance).floor().clamp(0, 2000);
    final int y = (point.dy / _tolerance).floor().clamp(0, 2000);
    return x * 4001 + y;
  }

  void _addPoint(Offset point) {
    _cells.add(_cell(point));
    // Bridge gaps so a fast drag still covers the ink between events.
    final List<Offset> stroke = _strokes.last;
    if (stroke.isNotEmpty) {
      final Offset previous = stroke.last;
      final double distance = (point - previous).distance;
      if (distance > _tolerance / 2) {
        final int steps = (distance / (_tolerance / 2)).ceil();
        for (var step = 1; step < steps; step++) {
          _cells.add(_cell(Offset.lerp(previous, point, step / steps)!));
        }
      }
    }
    stroke.add(point);
  }

  bool _nearDrawn(Offset point) {
    final int x = (point.dx / _tolerance).floor();
    final int y = (point.dy / _tolerance).floor();
    for (var dx = -1; dx <= 1; dx++) {
      for (var dy = -1; dy <= 1; dy++) {
        if (_cells.contains((x + dx) * 4001 + (y + dy))) return true;
      }
    }
    return false;
  }

  void _recompute() {
    if (_loading) return;
    double progress;
    if (_mask.isEmpty) {
      // The glyph could not be rasterised (no font yet): score by effort.
      final int points = _strokes.fold(0, (sum, stroke) => sum + stroke.length);
      progress = (points / 120).clamp(0.0, 1.0);
    } else {
      int covered = 0;
      for (final Offset point in _mask) {
        if (_nearDrawn(point)) covered++;
      }
      progress = covered / _inkCount;
    }
    if ((progress - _progress).abs() < 0.004) return;
    setState(() => _progress = progress);
    widget.onProgress(progress);
  }

  void _clear() {
    if (!widget.enabled) return;
    setState(() {
      _strokes.clear();
      _cells.clear();
      _progress = 0;
    });
    widget.onProgress(0);
  }

  void _undo() {
    if (!widget.enabled || _strokes.isEmpty) return;
    setState(() {
      _strokes.removeLast();
      _cells
        ..clear()
        ..addAll(_rebuildCells());
      _progress = 0;
    });
    _recompute();
  }

  Set<int> _rebuildCells() {
    final Set<int> cells = <int>{};
    for (final List<Offset> stroke in _strokes) {
      for (var index = 0; index < stroke.length; index++) {
        cells.add(_cell(stroke[index]));
        if (index > 0) {
          final Offset previous = stroke[index - 1];
          final double distance = (stroke[index] - previous).distance;
          if (distance > _tolerance / 2) {
            final int steps = (distance / (_tolerance / 2)).ceil();
            for (var step = 1; step < steps; step++) {
              cells.add(
                _cell(Offset.lerp(previous, stroke[index], step / steps)!),
              );
            }
          }
        }
      }
    }
    return cells;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = Size(constraints.maxWidth, constraints.maxHeight);
        _schedule(size);
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (PointerDownEvent event) {
                  if (!widget.enabled || _loading) return;
                  setState(() => _strokes.add(<Offset>[event.localPosition]));
                  _addPoint(event.localPosition);
                },
                onPointerMove: (PointerMoveEvent event) {
                  if (!widget.enabled || _loading || _strokes.isEmpty) return;
                  final Offset point = event.localPosition;
                  if ((point - _strokes.last.last).distance < 1.5) return;
                  setState(() => _addPoint(point));
                },
                onPointerUp: (PointerUpEvent event) {
                  if (_strokes.isNotEmpty) _recompute();
                },
                onPointerCancel: (PointerCancelEvent event) {
                  _recompute();
                },
                child: CustomPaint(
                  painter: _TracePainter(
                    letter: widget.letter,
                    strokes: _strokes,
                    loading: _loading,
                  ),
                ),
              ),
            ),
            if (!widget.enabled)
              const Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(color: Color(0x0A000000)),
                ),
              ),
            Positioned(
              right: 6,
              bottom: 4,
              child: Row(
                children: <Widget>[
                  IconButton(
                    key: const Key('trace-undo'),
                    tooltip: 'Undo',
                    onPressed: widget.enabled && _strokes.isNotEmpty
                        ? _undo
                        : null,
                    icon: const Icon(Icons.undo_rounded),
                    iconSize: 20,
                    color: _traceDark,
                  ),
                  IconButton(
                    key: const Key('trace-clear'),
                    tooltip: 'Clear',
                    onPressed: widget.enabled && _strokes.isNotEmpty
                        ? _clear
                        : null,
                    icon: const Icon(Icons.refresh_rounded),
                    iconSize: 20,
                    color: _traceDark,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter({
    required this.letter,
    required this.strokes,
    required this.loading,
  });

  final String letter;
  final List<List<Offset>> strokes;
  final bool loading;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final TextStyle base = TextStyle(
      fontFamily: traceFontFamily,
      fontSize: size.shortestSide * 0.72,
      fontWeight: FontWeight.w900,
    );
    final TextPainter outline = TextPainter(
      text: TextSpan(
        text: letter,
        style: base.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _traceGreen.withValues(alpha: 0.28),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final Offset origin = Offset(
      (size.width - outline.width) / 2,
      (size.height - outline.height) / 2,
    );
    outline.paint(canvas, origin);

    final TextPainter fill = TextPainter(
      text: TextSpan(
        text: letter,
        style: base.copyWith(color: _traceGreen.withValues(alpha: 0.10)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    fill.paint(canvas, origin);

    final Paint brush = Paint()
      ..color = _traceGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint dot = Paint()..color = _traceDark;
    for (final List<Offset> stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 7.5, dot);
        continue;
      }
      final Path path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (final Offset point in stroke.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, brush);
    }

    if (loading) {
      final TextPainter hint = TextPainter(
        text: const TextSpan(
          text: 'Preparing the letter…',
          style: TextStyle(
            color: Colors.black38,
            fontSize: 12,
            fontFamily: traceFontFamily,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      hint.paint(canvas, Offset(12, size.height - 22));
    }
  }

  @override
  bool shouldRepaint(_TracePainter oldDelegate) => true;
}
