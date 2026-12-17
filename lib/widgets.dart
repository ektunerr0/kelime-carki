import 'package:flutter/material.dart';

import 'hex_board.dart';
import 'theme.dart';

/// Altın ilerleme çubuğu (durak ilerlemesi).
class GoldBar extends StatelessWidget {
  const GoldBar({super.key, required this.value, this.height = 12, this.done = false});

  /// 0..1 arası ilerleme.
  final double value;
  final double height;

  /// Tamamlanan duraklarda yeşil olur.
  final bool done;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: Colors.black.withValues(alpha: 0.4)),
              if (value > 0)
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value.clamp(0.03, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(height / 2),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: done
                            ? const [Color(0xFF7BE39B), Color(0xFF2FA85A)]
                            : const [AppColors.goldLight, AppColors.goldDark],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// Geri butonlu ekran başlığı (harita, koleksiyon).
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 14, 6),
        child: Row(
          children: [
            RoundButton(
              icon: Icons.arrow_back_rounded,
              size: 42,
              onTap: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(title, style: display(26, color: AppColors.goldLight)),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          ],
        ),
      );
}

/// "KELİME PETEĞİ" logosu: iç içe geçen iki sıra petek taşı.
class PetekLogo extends StatelessWidget {
  const PetekLogo({super.key, this.cell = 50, this.wave});

  /// Bir peteğin genişliği.
  final double cell;

  /// 0..1 arası canlandırma değeri: petekler sırayla hafifçe zıplar.
  final double? wave;

  @override
  Widget build(BuildContext context) {
    const rows = ['KELİME', 'PETEĞİ'];
    final h = cell * 2 / 1.7320508075688772;
    return SizedBox(
      width: cell * 6.5,
      height: h * 1.75 + cell * 0.1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var r = 0; r < 2; r++)
            for (var i = 0; i < 6; i++)
              Positioned(
                left: cell * (i + r * 0.5),
                top: r * h * 0.75 + _bob(r * 6 + i),
                width: cell,
                height: h,
                child: CustomPaint(
                  painter: HexPainter(
                    fill: r == 0 ? AppColors.gold : AppColors.cell,
                    border: Colors.transparent,
                    borderWidth: 0,
                  ),
                  child: Center(
                    child: Text(
                      rows[r][i],
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: cell * 0.6,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        shadows: [
                          Shadow(
                              color: Colors.white.withValues(alpha: 0.6),
                              offset: const Offset(0, 1)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  double _bob(int i) {
    final w = wave;
    if (w == null) return 0;
    final t = w * 16 - i;
    if (t < 0 || t > 1) return 0;
    return -cell * 0.18 * (1 - (2 * t - 1) * (2 * t - 1));
  }
}
