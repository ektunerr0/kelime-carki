import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'level.dart';
import 'storage.dart';
import 'theme.dart';
import 'widgets/crossword_grid.dart';
import 'widgets/letter_wheel.dart';

const int hintCost = 25;
const int levelReward = 15;

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.levels,
    required this.startIndex,
    required this.storage,
  });

  final List<Level> levels;
  final int startIndex;
  final GameStorage storage;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final _rng = math.Random();
  late int _index;
  Set<String> _revealed = {};
  Set<String> _found = {};
  Set<String> _flash = {};
  List<String> _wheel = [];
  String _preview = '';
  String? _toast;
  bool _completed = false;
  Timer? _toastTimer;
  Timer? _flashTimer;

  Level get level => widget.levels[_index];
  GameStorage get storage => widget.storage;
  bool get _alreadyBeaten => level.id < storage.unlocked;

  @override
  void initState() {
    super.initState();
    _index = widget.startIndex;
    _loadLevel();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _flashTimer?.cancel();
    super.dispose();
  }

  void _loadLevel() {
    _revealed = _alreadyBeaten ? <String>{} : storage.revealed(level.id);
    _found = _computeFound();
    _flash = {};
    _wheel = List.of(level.letters)..shuffle(_rng);
    _preview = '';
    _toast = null;
    _completed = false;
  }

  Set<String> _computeFound() => {
        for (final w in level.words)
          if (w.cellKeys.every(_revealed.contains)) w.word,
      };

  void _showToast(String text) {
    _toastTimer?.cancel();
    setState(() => _toast = text);
    _toastTimer = Timer(const Duration(milliseconds: 1300), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  void _flashCells(Iterable<String> cells) {
    _flashTimer?.cancel();
    setState(() => _flash = cells.toSet());
    _flashTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _flash = {});
    });
  }

  void _onSubmit(String word) {
    if (_completed) return;
    final placement = level.find(word);
    if (placement == null) {
      HapticFeedback.lightImpact();
      _showToast('$word yok, tekrar dene');
      return;
    }
    if (_found.contains(word)) {
      _showToast('$word zaten bulundu');
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() {
      _revealed.addAll(placement.cellKeys);
      _found = _computeFound();
    });
    _flashCells(placement.cellKeys);
    _afterReveal();
  }

  void _hint() {
    if (_completed) return;
    final hidden =
        level.cells.keys.where((k) => !_revealed.contains(k)).toList();
    if (hidden.isEmpty) return;
    if (storage.coins < hintCost) {
      _showToast('İpucu için $hintCost altın gerekli');
      return;
    }
    final cell = hidden[_rng.nextInt(hidden.length)];
    storage.setCoins(storage.coins - hintCost);
    setState(() {
      _revealed.add(cell);
      _found = _computeFound();
    });
    _flashCells([cell]);
    _afterReveal();
  }

  void _shuffle() {
    if (_wheel.length < 2) return;
    var next = List.of(_wheel);
    for (var i = 0; i < 10; i++) {
      next.shuffle(_rng);
      if (next.join() != _wheel.join()) break;
    }
    setState(() => _wheel = next);
  }

  void _afterReveal() {
    final done = level.cells.keys.every(_revealed.contains);
    if (!done) {
      if (!_alreadyBeaten) storage.setRevealed(level.id, _revealed);
      return;
    }
    _completeLevel();
  }

  Future<void> _completeLevel() async {
    _completed = true;
    final firstTime = !_alreadyBeaten;
    if (firstTime) {
      await storage.setUnlocked(level.id + 1);
      await storage.setCoins(storage.coins + levelReward);
    }
    await storage.clearRevealed(level.id);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() {});
    final isLast = _index == widget.levels.length - 1;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgTop,
        title: const Text('Tebrikler! 🎉', textAlign: TextAlign.center),
        content: Text(
          isLast
              ? 'Tüm seviyeleri bitirdin!'
              : 'Seviye ${level.id} tamamlandı.'
                  '${firstTime ? '\n+$levelReward altın' : ''}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.ink,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isLast ? 'Ana Menü' : 'Sonraki Seviye'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (isLast) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _index++;
        _loadLevel();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context).size;
    final wheelSize =
        math.min(360.0, math.min(media.width * 0.66, media.height * 0.36));

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              _topBar(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: CrosswordGrid(
                    level: level,
                    revealed: _revealed,
                    flash: _flash,
                  ),
                ),
              ),
              SizedBox(height: 52, child: Center(child: _previewBar())),
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _roundButton(
                      icon: Icons.shuffle,
                      label: 'Karıştır',
                      onTap: _shuffle,
                    ),
                    const SizedBox(width: 8),
                    LetterWheel(
                      letters: _wheel,
                      size: wheelSize,
                      onSubmit: _onSubmit,
                      onChanged: (w) => setState(() => _preview = w),
                    ),
                    const SizedBox(width: 8),
                    _roundButton(
                      icon: Icons.lightbulb,
                      label: '$hintCost',
                      onTap: _hint,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Text(
              'SEVİYE ${level.id}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ),
          CoinChip(coins: storage.coins),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _previewBar() {
    final text = _preview.isNotEmpty ? _preview : (_toast ?? '');
    if (text.isEmpty) {
      return Text(
        '${_found.length} / ${level.words.length} kelime',
        style: const TextStyle(color: Colors.white70, fontSize: 15),
      );
    }
    final isPreview = _preview.isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      decoration: BoxDecoration(
        color: isPreview ? Colors.white : Colors.black38,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isPreview ? AppColors.ink : Colors.white,
          fontSize: isPreview ? 26 : 16,
          fontWeight: FontWeight.w800,
          letterSpacing: isPreview ? 3 : 0.5,
        ),
      ),
    );
  }

  Widget _roundButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.white24,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(icon, color: AppColors.gold, size: 26),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}
