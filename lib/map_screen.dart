import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'collection_screen.dart';
import 'hex_board.dart';
import 'instruments.dart';
import 'storage.dart';
import 'theme.dart';

/// İlerleme haritası: her durak 30 bölüm, sonunda bir enstrüman.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.storage, required this.onPlay});
  final GameStorage storage;
  final VoidCallback onPlay;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

const double _headerH = 112;
const double _rowH = 74;
const int _perRow = 5;
const double _sectionH = _headerH + (levelsPerStage / _perRow) * _rowH + 40;

class _MapScreenState extends State<MapScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);
  late final ScrollController _scroll;

  int get current => widget.storage.level;

  @override
  void initState() {
    super.initState();
    final stage = stageOf(current);
    final row = ((current - 1) % levelsPerStage) ~/ _perRow;
    _scroll = ScrollController(
      initialScrollOffset: math.max(0, (stage - 1) * _sectionH + _headerH + row * _rowH - 220),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stages = math.max(instruments.length, stageOf(current) + 1);
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Expanded(
                      child: Text(
                        'HARİTA',
                        style: TextStyle(
                          color: AppColors.gold,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    ChipCounter(chips: widget.storage.chips),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _scroll,
                  itemExtent: _sectionH,
                  itemCount: stages,
                  itemBuilder: (context, i) => _section(i + 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(int stage) {
    final first = (stage - 1) * levelsPerStage + 1;
    final done = (current - first).clamp(0, levelsPerStage).toInt();
    final ins = instrumentForStage(stage);
    final stageDone = done >= levelsPerStage;
    final active = current >= first && !stageDone;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            height: _headerH - 20,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: active ? Colors.white.withValues(alpha: 0.14) : Colors.white10,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: stageDone ? AppColors.found : (active ? AppColors.gold : Colors.transparent),
                width: 2,
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: ins == null
                        ? const Icon(Icons.emoji_events, color: AppColors.gold, size: 44)
                        : InstrumentImage(instrument: ins, locked: !stageDone),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$stage. DURAK',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                        ),
                      ),
                      Text(
                        ins == null ? 'Ödül: 300 çip' : 'Ödül: ${ins.name}',
                        style: TextStyle(
                          color: stageDone ? AppColors.found : AppColors.gold,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: done / levelsPerStage,
                          minHeight: 8,
                          backgroundColor: Colors.white12,
                          color: stageDone ? AppColors.found : AppColors.gold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$done / $levelsPerStage bölüm',
                        style: const TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _path(first)),
        ],
      ),
    );
  }

  Widget _path(int first) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final step = w / _perRow;
      Offset pos(int k) {
        final row = k ~/ _perRow;
        var col = k % _perRow;
        if (row.isOdd) col = _perRow - 1 - col; // yılan gibi kıvrılan yol
        return Offset(step * (col + 0.5), _rowH * (row + 0.5));
      }

      final points = [for (var k = 0; k < levelsPerStage; k++) pos(k)];
      final doneCount = (current - first).clamp(0, levelsPerStage).toInt();
      return AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) => Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _RoadPainter(points, doneCount)),
            ),
            for (var k = 0; k < levelsPerStage; k++) _node(first + k, points[k], k == levelsPerStage - 1),
          ],
        ),
      );
    });
  }

  Widget _node(int level, Offset p, bool isLast) {
    final done = level < current;
    final isCurrent = level == current;
    final r = isLast ? 30.0 : 25.0;
    final scale = isCurrent ? 1.0 + 0.12 * _pulse.value : 1.0;
    final fill = done ? AppColors.gold : (isCurrent ? Colors.white : const Color(0xFF3A2A1C));
    return Positioned(
      left: p.dx - r * 0.866,
      top: p.dy - r,
      width: r * 1.732,
      height: r * 2,
      child: GestureDetector(
        onTap: isCurrent ? widget.onPlay : null,
        child: Transform.scale(
          scale: scale,
          child: CustomPaint(
            painter: HexPainter(
              fill: fill,
              border: isCurrent ? AppColors.gold : (done ? AppColors.goldDark : Colors.white12),
              borderWidth: isCurrent ? 4 : 2,
            ),
            child: Center(
              child: isLast
                  ? Icon(Icons.music_note,
                      color: done ? AppColors.ink : (isCurrent ? AppColors.ink : Colors.white38), size: 26)
                  : Text(
                      '$level',
                      style: TextStyle(
                        color: done || isCurrent ? AppColors.ink : Colors.white38,
                        fontWeight: FontWeight.w900,
                        fontSize: level >= 100 ? 12 : 15,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  _RoadPainter(this.points, this.done);
  final List<Offset> points;
  final int done;

  @override
  void paint(Canvas canvas, Size size) {
    for (var k = 0; k < points.length - 1; k++) {
      final paint = Paint()
        ..color = k < done ? AppColors.gold : Colors.white24
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(points[k], points[k + 1], paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RoadPainter old) => old.done != done;
}
