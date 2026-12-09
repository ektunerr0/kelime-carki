import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app.dart';
import 'collection_screen.dart';
import 'daily_bonus.dart';
import 'game_screen.dart';
import 'hex_board.dart';
import 'instruments.dart';
import 'map_screen.dart';
import 'shop_screen.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await showDailyBonusIfNeeded(context, appStorage);
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) setState(() {});
  }

  void _play() => _go(const GameScreen());

  void _openMap() => _go(MapScreen(
        storage: appStorage,
        onPlay: () {
          Navigator.of(context).pop();
          _play();
        },
      ));

  @override
  Widget build(BuildContext context) {
    final storage = appStorage;
    final level = storage.level;
    final stage = stageOf(level);
    final done = (level - 1) % levelsPerStage;
    final ins = instrumentForStage(stage);

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [ChipCounter(chips: storage.chips, onTap: () => _go(const ShopScreen()))],
                    ),
                  ),
                  const Spacer(),
                  _logo(),
                  const SizedBox(height: 18),
                  const Text(
                    'KELİME PETEĞİ',
                    style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 4))],
                    ),
                  ),
                  const Text('Petekleri her yöne kaydır, kelimeleri bul',
                      style: TextStyle(color: Colors.white70, fontSize: 15)),
                  const SizedBox(height: 24),
                  GestureDetector(
                    onTap: _openMap,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 64,
                              height: 64,
                              child: ins == null
                                  ? const Icon(Icons.emoji_events, color: AppColors.gold, size: 40)
                                  : InstrumentImage(instrument: ins, locked: true),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('$stage. DURAK',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                                Text(ins == null ? 'Ödül: 300 çip' : 'Ödül: ${ins.name}',
                                    style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: done / levelsPerStage,
                                    minHeight: 8,
                                    backgroundColor: Colors.white12,
                                    color: AppColors.gold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text('$done / $levelsPerStage bölüm',
                                    style: const TextStyle(color: Colors.white60, fontSize: 12)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: Colors.white54),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.ink,
                      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    onPressed: _play,
                    child: Text('OYNA  •  BÖLÜM $level',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _menuButton(Icons.map, 'Harita', _openMap),
                      _menuButton(Icons.music_note, 'Koleksiyon', () => _go(CollectionScreen(storage: storage))),
                      _menuButton(Icons.storefront, 'Mağaza', () => _go(const ShopScreen()),
                          badge: !storage.starterBought),
                    ],
                  ),
                  const Spacer(flex: 2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _menuButton(IconData icon, String label, VoidCallback onTap, {bool badge = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Material(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: SizedBox(
            width: 96,
            height: 84,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: AppColors.gold, size: 32),
                      const SizedBox(height: 6),
                      Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                if (badge)
                  Positioned(
                    right: -4,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.wrong,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('FIRSAT',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Ana ekrandaki petek logosu (hafifçe süzülür).
  Widget _logo() {
    const letters = ['🐝', 'K', 'E', 'L', 'İ', 'M', 'E'];
    const r = 28.0;
    const w = 1.7320508075688772 * r;
    final centers = <Offset>[
      Offset.zero,
      for (var k = 0; k < 6; k++) Offset(math.cos((k - 2) * math.pi / 3), math.sin((k - 2) * math.pi / 3)) * w,
    ];
    const box = w * 3 + 10;
    return AnimatedBuilder(
      animation: _float,
      builder: (context, _) {
        final t = _float.value * 2 * math.pi;
        return SizedBox(
          width: box,
          height: box,
          child: Stack(
            children: [
              for (var i = 0; i < centers.length; i++)
                Positioned(
                  left: box / 2 + centers[i].dx - w / 2,
                  top: box / 2 + centers[i].dy - r + math.sin(t + i) * 3,
                  width: w,
                  height: r * 2,
                  child: CustomPaint(
                    painter: HexPainter(
                      fill: i == 0 ? AppColors.gold : AppColors.cell,
                      border: AppColors.cellBorder,
                      borderWidth: 2,
                    ),
                    child: Center(
                      child: Text(letters[i],
                          style: const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w900)),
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
