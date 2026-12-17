import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'board.dart';
import 'sfx.dart';
import 'theme.dart';

enum SelectMode { none, selecting, correct, wrong }

/// Bal peteği şeklindeki harf tahtası. Parmağı komşu petekler üzerinde
/// her yöne (sağa, sola, çapraz yukarı/aşağı) kaydırarak kelime seçilir.
class HexBoard extends StatefulWidget {
  const HexBoard({
    super.key,
    required this.board,
    required this.foundCells,
    required this.hintCells,
    this.spotlight = const {},
    required this.selection,
    required this.mode,
    required this.enabled,
    required this.shake,
    required this.wave,
    required this.onSelectionChanged,
    required this.onSubmit,
  });

  final Board board;
  final Set<int> foundCells;
  final Set<int> hintCells;
  final Set<int> spotlight;
  final List<int> selection;
  final SelectMode mode;
  final bool enabled;
  final Animation<double> shake;
  final Animation<double> wave;
  final ValueChanged<List<int>> onSelectionChanged;
  final ValueChanged<List<int>> onSubmit;

  @override
  State<HexBoard> createState() => _HexBoardState();
}

class _HexBoardState extends State<HexBoard> {
  final List<int> _path = [];
  List<Offset> _centers = const [];
  double _radius = 0;

  Board get board => widget.board;

  void _layout(Size size) {
    final rows = board.rows;
    final cols = board.cols;
    const sqrt3 = 1.7320508075688772;
    final byW = size.width / (sqrt3 * (cols + 0.5));
    final byH = size.height / (2 + 1.5 * (rows - 1));
    _radius = math.min(math.min(byW, byH), 58.0);
    final w = sqrt3 * _radius;
    final boardW = w * (cols + 0.5);
    final boardH = _radius * (2 + 1.5 * (rows - 1));
    final ox = (size.width - boardW) / 2;
    final oy = (size.height - boardH) / 2;
    _centers = [
      for (var i = 0; i < rows * cols; i++)
        Offset(
          ox + w * ((i % cols) + 0.5 + ((i ~/ cols).isOdd ? 0.5 : 0)),
          oy + _radius + (i ~/ cols) * 1.5 * _radius,
        ),
    ];
  }

  int? _hit(Offset p) {
    for (var i = 0; i < _centers.length; i++) {
      if ((p - _centers[i]).distance < _radius * 0.82) return i;
    }
    return null;
  }

  void _down(Offset p) {
    if (!widget.enabled) return;
    _path.clear();
    final i = _hit(p);
    if (i != null && !widget.foundCells.contains(i)) {
      _path.add(i);
      Sfx.letter(1);
      HapticFeedback.selectionClick();
    }
    widget.onSelectionChanged(List.of(_path));
  }

  void _move(Offset p) {
    if (!widget.enabled || _path.isEmpty) return;
    final i = _hit(p);
    if (i == null || i == _path.last) return;
    if (_path.length >= 2 && _path[_path.length - 2] == i) {
      _path.removeLast(); // geri dönünce son harfi bırak
    } else if (!_path.contains(i) &&
        !widget.foundCells.contains(i) &&
        board.isAdjacent(_path.last, i)) {
      _path.add(i);
      Sfx.letter(_path.length);
      HapticFeedback.selectionClick();
    } else {
      return;
    }
    widget.onSelectionChanged(List.of(_path));
  }

  void _up() {
    if (!widget.enabled) return;
    final path = List.of(_path);
    _path.clear();
    widget.onSubmit(path);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      _layout(constraints.biggest);
      final cellW = 1.7320508075688772 * _radius;
      final selected = widget.selection;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanDown: (d) => _down(d.localPosition),
        onPanUpdate: (d) => _move(d.localPosition),
        onPanEnd: (_) => _up(),
        onPanCancel: _up,
        child: AnimatedBuilder(
          animation: Listenable.merge([widget.shake, widget.wave]),
          builder: (context, _) {
            final shakeDx = widget.mode == SelectMode.wrong
                ? math.sin(widget.shake.value * math.pi * 6) *
                    _radius * 0.18 * (1 - widget.shake.value)
                : 0.0;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < _centers.length; i++)
                  Positioned(
                    left: _centers[i].dx - cellW / 2,
                    top: _centers[i].dy - _radius,
                    width: cellW,
                    height: _radius * 2,
                    child: _buildCell(i, selected, shakeDx),
                  ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _PathPainter(
                        points: [
                          for (final i in selected)
                            _centers[i] +
                                Offset(widget.mode == SelectMode.wrong ? shakeDx : 0, 0),
                        ],
                        color: _lineColor(widget.mode).withValues(alpha: 0.75),
                        width: _radius * 0.22,
                      ),
                    ),
                  ),
                ),
                // Seçili harfler çizginin üstünde kalsın, okunsun.
                for (final i in selected)
                  Positioned(
                    left: _centers[i].dx - cellW / 2 + (widget.mode == SelectMode.wrong ? shakeDx : 0),
                    top: _centers[i].dy - _radius,
                    width: cellW,
                    height: _radius * 2,
                    child: IgnorePointer(
                      child: Center(
                        child: Text(
                          board.letters[i],
                          style: TextStyle(
                            fontSize: _radius * 0.84,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            color: widget.mode == SelectMode.selecting ? AppColors.ink : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );
    });
  }

  Color _lineColor(SelectMode m) => switch (m) {
        SelectMode.correct => const Color(0xFF1F7A41),
        SelectMode.wrong => const Color(0xFF8E1B1B),
        _ => AppColors.goldDark,
      };

  Widget _buildCell(int i, List<int> selected, double shakeDx) {
    final inSel = selected.contains(i);
    final found = widget.foundCells.contains(i);
    final hint = widget.hintCells.contains(i) && !found;
    final lit = widget.spotlight.contains(i) && !found;

    Color fill = AppColors.cell;
    Color text = AppColors.ink;
    var scale = 1.0;
    var dx = 0.0;
    if (found) {
      fill = AppColors.found;
      text = Colors.white;
    } else if (lit) {
      fill = const Color(0xFFB5F0E7);
      scale = 1.06;
    }
    if (inSel) {
      switch (widget.mode) {
        case SelectMode.selecting:
        case SelectMode.none:
          fill = AppColors.selecting;
          text = AppColors.ink;
          scale = 1.08;
        case SelectMode.correct:
          fill = AppColors.correct;
          text = Colors.white;
          scale = 1.16;
        case SelectMode.wrong:
          fill = AppColors.wrong;
          text = Colors.white;
          dx = shakeDx;
      }
    }

    // Bölüm sonu dalga animasyonu
    final r = i ~/ board.cols;
    final c = i % board.cols;
    final t = ((widget.wave.value - (r + c) * 0.05) / 0.35).clamp(0.0, 1.0).toDouble();
    scale *= 1 + 0.25 * math.sin(math.pi * t);

    return Transform.translate(
      offset: Offset(dx, 0),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: fill),
          duration: const Duration(milliseconds: 180),
          builder: (context, color, _) => CustomPaint(
            painter: HexPainter(
              fill: color ?? fill,
              border: AppColors.hint,
              borderWidth: (hint || lit) ? _radius * 0.12 : 0,
            ),
            child: Center(
              child: Text(
                inSel ? '' : board.letters[i],
                style: TextStyle(
                  fontSize: _radius * 0.78,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  color: hint && !inSel ? AppColors.tealDark : text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sivri tepeli, köşeleri yuvarlak, kabartmalı petek taşı çizer:
/// altta kalınlık, üstte parlama (harf taşlarıyla aynı görünüm).
class HexPainter extends CustomPainter {
  HexPainter({
    required this.fill,
    required this.border,
    required this.borderWidth,
    this.flat = false,
  });
  final Color fill;
  final Color border;
  final double borderWidth;

  /// Kilitli duraklar gibi sönük petekler: kalınlık ve parlama yok.
  final bool flat;

  static Path _hex(Offset c, double r) {
    final pts = [
      for (var k = 0; k < 6; k++)
        c + Offset(math.cos((60 * k - 90) * math.pi / 180), math.sin((60 * k - 90) * math.pi / 180)) * r,
    ];
    final path = Path();
    for (var k = 0; k < 6; k++) {
      final p = pts[k];
      final a = Offset.lerp(p, pts[(k + 5) % 6], 0.2)!;
      final b = Offset.lerp(p, pts[(k + 1) % 6], 0.2)!;
      k == 0 ? path.moveTo(a.dx, a.dy) : path.lineTo(a.dx, a.dy);
      path.quadraticBezierTo(p.dx, p.dy, b.dx, b.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final full = size.height / 2;
    final r = full * 0.93;
    final depth = flat ? 0.0 : full * 0.09;
    final center = Offset(size.width / 2, full - depth / 2);
    final face = _hex(center, r);
    if (!flat) {
      final base = _hex(center + Offset(0, depth), r);
      canvas.drawShadow(base, Colors.black, 3, false);
      canvas.drawPath(base, Paint()..color = Color.lerp(fill, const Color(0xFF5A2A00), 0.5)!);
    }
    final rect = Rect.fromCircle(center: center, radius: r);
    canvas.drawPath(
      face,
      flat
          ? (Paint()..color = fill)
          : (Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(fill, Colors.white, 0.4)!,
                fill,
                Color.lerp(fill, AppColors.goldDark, 0.1)!,
              ],
              stops: const [0, 0.6, 1],
            ).createShader(rect)),
    );
    if (!flat) {
      final gloss = Rect.fromCenter(
          center: center - Offset(0, r * 0.45), width: r * 1.15, height: r * 0.5);
      canvas.drawOval(
        gloss,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: 0.5), Colors.white.withValues(alpha: 0)],
          ).createShader(gloss),
      );
    }
    if (borderWidth > 0) {
      canvas.drawPath(
        face,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant HexPainter old) =>
      old.fill != fill || old.border != border || old.borderWidth != borderWidth || old.flat != flat;
}

class _PathPainter extends CustomPainter {
  _PathPainter({required this.points, required this.color, required this.width});
  final List<Offset> points;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => true;
}
