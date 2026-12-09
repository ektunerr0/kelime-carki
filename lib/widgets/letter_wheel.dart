import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// Parmağı harflerin üzerinde gezdirerek kelime oluşturulan çark.
class LetterWheel extends StatefulWidget {
  const LetterWheel({
    super.key,
    required this.letters,
    required this.size,
    required this.onSubmit,
    required this.onChanged,
  });

  final List<String> letters;
  final double size;
  final ValueChanged<String> onSubmit;
  final ValueChanged<String> onChanged;

  @override
  State<LetterWheel> createState() => _LetterWheelState();
}

class _LetterWheelState extends State<LetterWheel> {
  final List<int> _path = [];
  Offset? _finger;

  double get _letterRadius =>
      widget.letters.length <= 5 ? widget.size * 0.13 : widget.size * 0.11;

  List<Offset> get _positions {
    final n = widget.letters.length;
    final center = Offset(widget.size / 2, widget.size / 2);
    final radius = widget.size / 2 - _letterRadius - 10;
    return [
      for (var i = 0; i < n; i++)
        center +
            Offset(
              math.cos(-math.pi / 2 + 2 * math.pi * i / n),
              math.sin(-math.pi / 2 + 2 * math.pi * i / n),
            ) *
                radius,
    ];
  }

  String get _word => _path.map((i) => widget.letters[i]).join();

  @override
  void didUpdateWidget(covariant LetterWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.letters != widget.letters) {
      _path.clear();
      _finger = null;
    }
  }

  int? _hit(Offset p) {
    final pos = _positions;
    for (var i = 0; i < pos.length; i++) {
      if ((p - pos[i]).distance <= _letterRadius * 1.05) return i;
    }
    return null;
  }

  void _start(Offset p) {
    final i = _hit(p);
    setState(() {
      _path.clear();
      _finger = p;
      if (i != null) {
        _path.add(i);
        HapticFeedback.selectionClick();
      }
    });
    widget.onChanged(_word);
  }

  void _move(Offset p) {
    final i = _hit(p);
    var changed = false;
    if (i != null) {
      if (!_path.contains(i)) {
        _path.add(i);
        changed = true;
        HapticFeedback.selectionClick();
      } else if (_path.length >= 2 && _path[_path.length - 2] == i) {
        // Geri dönerek son harfi iptal et
        _path.removeLast();
        changed = true;
      }
    }
    setState(() => _finger = p);
    if (changed) widget.onChanged(_word);
  }

  void _end({bool submit = true}) {
    final word = _word;
    setState(() {
      _path.clear();
      _finger = null;
    });
    widget.onChanged('');
    if (submit && word.length >= 2) widget.onSubmit(word);
  }

  @override
  Widget build(BuildContext context) {
    final pos = _positions;
    final r = _letterRadius;
    return GestureDetector(
      onPanDown: (d) => _start(d.localPosition),
      onPanUpdate: (d) => _move(d.localPosition),
      onPanEnd: (_) => _end(),
      onPanCancel: () => _end(submit: false),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x22FFFFFF),
                ),
              ),
            ),
            Positioned.fill(
              child: CustomPaint(
                painter: _LinePainter(
                  points: [for (final i in _path) pos[i]],
                  finger: _path.isEmpty ? null : _finger,
                ),
              ),
            ),
            for (var i = 0; i < widget.letters.length; i++)
              Positioned(
                left: pos[i].dx - r,
                top: pos[i].dy - r,
                width: r * 2,
                height: r * 2,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _path.contains(i) ? AppColors.gold : Colors.white,
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3)),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.letters[i],
                    style: TextStyle(
                      fontSize: r * 0.95,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({required this.points, required this.finger});
  final List<Offset> points;
  final Offset? finger;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final paint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    if (finger != null) path.lineTo(finger!.dx, finger!.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => true;
}
