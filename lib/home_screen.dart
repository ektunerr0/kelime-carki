import 'package:flutter/material.dart';

import 'game_screen.dart';
import 'level.dart';
import 'storage.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Level>? _levels;
  GameStorage? _storage;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final levels = await LevelRepo.load();
    final storage = await GameStorage.load();
    if (!mounted) return;
    setState(() {
      _levels = levels;
      _storage = storage;
    });
  }

  Future<void> _open(int index) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => GameScreen(
        levels: _levels!,
        startIndex: index,
        storage: _storage!,
      ),
    ));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final levels = _levels;
    final storage = _storage;
    if (levels == null || storage == null) {
      return const Scaffold(
        body: GradientBackground(
          child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
        ),
      );
    }

    final allDone = storage.unlocked > levels.length;
    final current = storage.unlocked - 1 >= levels.length
        ? levels.length - 1
        : storage.unlocked - 1;

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: CoinChip(coins: storage.coins),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'KELİME\nÇARKI',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 48,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                      shadows: [Shadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 4))],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Harfleri birleştir, kelimeleri bul',
                    style: TextStyle(color: Colors.white70, fontSize: 15),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.ink,
                      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    onPressed: () => _open(current),
                    child: Text(
                      allDone ? 'TEKRAR OYNA' : 'OYNA  •  SEVİYE ${current + 1}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 5,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                      ),
                      itemCount: levels.length,
                      itemBuilder: (context, i) {
                        final id = levels[i].id;
                        final open = id <= storage.unlocked;
                        final done = id < storage.unlocked;
                        return Material(
                          color: done
                              ? AppColors.gold
                              : open
                                  ? Colors.white
                                  : Colors.white12,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: open ? () => _open(i) : null,
                            child: Center(
                              child: open
                                  ? Text(
                                      '$id',
                                      style: const TextStyle(
                                        color: AppColors.ink,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    )
                                  : const Icon(Icons.lock, color: Colors.white38, size: 20),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
