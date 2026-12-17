import 'package:flutter/material.dart';

import 'ads.dart';
import 'app.dart';
import 'collection_screen.dart';
import 'daily_bonus.dart';
import 'game_screen.dart';
import 'instruments.dart';
import 'map_screen.dart';
import 'shop_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  /// Logodaki petekler birkaç saniyede bir sırayla zıplar.
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Önce gizlilik izinleri (reklam onayı, iPhone takip izni), sonra günlük bonus.
      await Ads.instance.init();
      if (!mounted) return;
      await showDailyBonusIfNeeded(context, appStorage);
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _wave.dispose();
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

  Future<void> _settings() async {
    await showGameDialog<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => GameDialogFrame(
          title: 'AYARLAR',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SettingRow(
                icon: appStorage.soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                label: 'Ses efektleri',
                value: appStorage.soundOn,
                onChanged: (v) async {
                  await appStorage.setSoundOn(v);
                  set(() {});
                },
              ),
              ValueListenableBuilder<bool>(
                valueListenable: Ads.instance.privacyOptionsRequired,
                builder: (context, req, _) => req
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: CandyButton.label(
                          'Gizlilik ayarları',
                          color: CandyColor.cream,
                          height: 46,
                          fontSize: 17,
                          icon: Icons.shield_outlined,
                          onTap: Ads.instance.showPrivacyOptions,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              CandyButton.label('Tamam', width: 180, onTap: () => Navigator.pop(ctx)),
              const SizedBox(height: 6),
              const Text('Kelime Peteği · EC Works',
                  style: TextStyle(color: Colors.white38, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final storage = appStorage;
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                child: Row(
                  children: [
                    RoundButton(icon: Icons.settings_rounded, onTap: _settings),
                    const Spacer(),
                    ChipCounter(chips: storage.chips, onTap: () => _go(const ShopScreen())),
                  ],
                ),
              ),
              const Spacer(),
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _wave,
                  builder: (context, _) => PetekLogo(cell: 52, wave: _wave.value),
                ),
              ),
              const SizedBox(height: 12),
              Text('Petekleri kaydır, kelimeleri bul!',
                  style: display(17,
                      color: AppColors.cream.withValues(alpha: 0.85), w: FontWeight.w700)),
              const Spacer(),
              _StageCard(level: storage.level, onTap: _openMap),
              const SizedBox(height: 22),
              CandyButton.label(
                'OYNA',
                width: 250,
                height: 66,
                fontSize: 30,
                icon: Icons.play_arrow_rounded,
                onTap: _play,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: 350,
                child: Row(
                  children: [
                    _menuButton(Icons.map_rounded, 'Harita', CandyColor.plum, _openMap),
                    _menuButton(Icons.music_note_rounded, 'Koleksiyon', CandyColor.plum,
                        () => _go(CollectionScreen(storage: storage))),
                    _menuButton(Icons.storefront_rounded, 'Mağaza', CandyColor.cream,
                        () => _go(const ShopScreen()),
                        badge: !storage.starterBought),
                  ],
                ),
              ),
              const Spacer(flex: 2),
              // İlk bölümler tamamen reklamsız
              if (storage.level > adFreeLevels) const AdBanner(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuButton(IconData icon, String label, CandyColor color, VoidCallback onTap,
      {bool badge = false}) {
    final dark = color == CandyColor.plum;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            CandyButton(
              color: color,
              height: 66,
              padding: 6,
              onTap: onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: dark ? AppColors.goldLight : AppColors.ink, size: 28),
                  Text(label,
                      maxLines: 1,
                      style: TextStyle(
                          color: dark ? Colors.white : AppColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.2)),
                ],
              ),
            ),
            if (badge)
              Positioned(
                right: -4,
                top: -9,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.wrong,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('Fırsat',
                        style: TextStyle(
                            color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bölüm kartı: bölüm numarası, duraktaki ilerleme ve kazanılacak enstrüman.
class _StageCard extends StatelessWidget {
  const _StageCard({required this.level, required this.onTap});
  final int level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final stage = stageOf(level);
    final done = (level - 1) % levelsPerStage;
    final ins = instrumentForStage(stage);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 330,
        padding: const EdgeInsets.all(12),
        decoration: panelDecoration(radius: 20),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 76,
                height: 76,
                child: ins == null
                    ? const Center(child: StarIcon(size: 48))
                    : InstrumentImage(instrument: ins, locked: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Bölüm $level', style: display(24))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('$stage. durak',
                            style: const TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  GoldBar(value: done / levelsPerStage),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(ins == null ? 'Ödül: $stageReward çip' : 'Ödül: ${ins.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 14,
                                fontWeight: FontWeight.w700)),
                      ),
                      Text('$done / $levelsPerStage',
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 13, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        decoration: panelDecoration(radius: 16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.goldLight),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            Switch(
              value: value,
              activeThumbColor: AppColors.ink,
              activeTrackColor: AppColors.gold,
              onChanged: onChanged,
            ),
          ],
        ),
      );
}
