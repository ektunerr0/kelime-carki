import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game_screen.dart';
import 'hex_board.dart';
import 'storage.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  GameStorage? _storage;
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void initState() {
    super.initState();
    GameStorage.load().then((s) {
      if (mounted) setState(() => _storage = s);
    });
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => GameScreen(storage: _storage!),
    ));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final storage = _storage;
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: storage == null
              ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
              : Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: CoinChip(coins: storage.coins),
                      ),
                    ),
                    const Spacer(),
                    _logo(),
                    const SizedBox(height: 24),
                    const Text(
                      'KELİME PETEĞİ',
                      style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        shadows: [
                          Shadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 4)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Petekleri her yöne kaydır, kelimeleri bul',
                      style: TextStyle(color: Colors.white70, fontSize: 15),
                    ),
                    const SizedBox(height: 36),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.ink,
                        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      ),
                      onPressed: _play,
                      child: Text(
                        'OYNA  •  SEVİYE ${storage.level}',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const Spacer(flex: 2),
                  ],
                ),
        ),
      ),
    );
  }

  /// Ana ekrandaki küçük petek logosu (hafifçe süzülür).
  Widget _logo() {
    const letters = ['🐝', 'K', 'E', 'L', 'İ', 'M', 'E'];
    const r = 30.0;
    const w = 1.7320508075688772 * r;
    // Ortada bir petek, çevresinde altı petek
    final centers = <Offset>[
      Offset.zero,
      for (var k = 0; k < 6; k++)
        Offset(math.cos((k - 2) * math.pi / 3), math.sin((k - 2) * math.pi / 3)) * w,
    ];
    return AnimatedBuilder(
      animation: _float,
      builder: (context, _) {
        final t = _float.value * 2 * math.pi;
        return SizedBox(
          width: w * 3 + 10,
          height: w * 3 + 10,
          child: Stack(
            children: [
              for (var i = 0; i < centers.length; i++)
                Positioned(
                  left: (w * 3 + 10) / 2 + centers[i].dx - w / 2,
                  top: (w * 3 + 10) / 2 + centers[i].dy - r + math.sin(t + i) * 3,
                  width: w,
                  height: r * 2,
                  child: CustomPaint(
                    painter: HexPainter(
                      fill: i == 0 ? AppColors.gold : AppColors.cell,
                      border: AppColors.cellBorder,
                      borderWidth: 2,
                    ),
                    child: Center(
                      child: Text(
                        letters[i],
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
