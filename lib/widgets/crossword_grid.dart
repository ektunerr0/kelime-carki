import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../level.dart';
import '../theme.dart';

/// Çengel bulmaca ızgarası.
class CrosswordGrid extends StatelessWidget {
  const CrosswordGrid({
    super.key,
    required this.level,
    required this.revealed,
    required this.flash,
  });

  final Level level;
  final Set<String> revealed;
  final Set<String> flash;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const gap = 4.0;
      final byWidth = (c.maxWidth - gap * (level.cols - 1)) / level.cols;
      final byHeight = (c.maxHeight - gap * (level.rows - 1)) / level.rows;
      final size = math.max(8.0, math.min(math.min(byWidth, byHeight), 64.0));
      final width = size * level.cols + gap * (level.cols - 1);
      final height = size * level.rows + gap * (level.rows - 1);

      return Center(
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              for (final e in level.cells.entries)
                _positioned(e.key, e.value, size, gap),
            ],
          ),
        ),
      );
    });
  }

  Widget _positioned(String key, String letter, double size, double gap) {
    final parts = key.split(',');
    final row = int.parse(parts[0]);
    final col = int.parse(parts[1]);
    return Positioned(
      left: col * (size + gap),
      top: row * (size + gap),
      width: size,
      height: size,
      child: _Cell(
        letter: letter,
        size: size,
        shown: revealed.contains(key),
        flash: flash.contains(key),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.letter,
    required this.size,
    required this.shown,
    required this.flash,
  });

  final String letter;
  final double size;
  final bool shown;
  final bool flash;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: flash ? 1.18 : 1.0,
      duration: const Duration(milliseconds: 200),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: shown ? AppColors.gold : AppColors.cellEmpty,
          borderRadius: BorderRadius.circular(size * 0.18),
        ),
        alignment: Alignment.center,
        child: shown
            ? Text(
                letter,
                style: TextStyle(
                  fontSize: size * 0.55,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              )
            : null,
      ),
    );
  }
}
