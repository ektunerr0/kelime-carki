import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'board.dart';
import 'hex_board.dart';
import 'storage.dart';
import 'theme.dart';

const int letterJokerCost = 20;
const int firstLettersJokerCost = 40;
const int wordJokerCost = 60;
const int levelReward = 20;

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.storage});
  final GameStorage storage;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  final _rng = math.Random();
  late Board _board;
  Set<int> _found = {};
  Map<int, int> _hints = {};
  List<int> _selection = [];
  SelectMode _mode = SelectMode.none;
  bool _busy = false;
  String? _toast;
  Color _toastColor = Colors.black45;
  Timer? _toastTimer;

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  GameStorage get storage => widget.storage;

  @override
  void initState() {
    super.initState();
    _loadLevel(storage.level);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _shake.dispose();
    _wave.dispose();
    super.dispose();
  }

  void _loadLevel(int level) {
    final saved = storage.board(level);
    if (saved != null) {
      _board = saved;
      _found = storage.found(level);
      _hints = storage.hints(level);
    } else {
      // Yeni tahta: son seviyelerde çıkan kelimeler tekrar gelmesin
      _board = Board.generate(
        level,
        exclude: storage.recentWords.toSet(),
        seed: _rng.nextInt(1 << 30),
      );
      _found = {};
      _hints = {};
      final board = _board;
      storage.clearLevel(level).then((_) => storage.setBoard(board));
    }
    _selection = [];
    _mode = SelectMode.none;
    _busy = false;
    _wave.value = 0;
  }

  Set<int> get _foundCells => {
        for (final i in _found) ..._board.words[i].path,
      };

  Set<int> get _hintCells => {
        for (final e in _hints.entries)
          if (!_found.contains(e.key)) ..._board.words[e.key].path.take(e.value),
      };

  List<int> get _unfound => [
        for (var i = 0; i < _board.words.length; i++)
          if (!_found.contains(i)) i,
      ];

  void _save() {
    storage.setFound(_board.level, _found);
    storage.setHints(_board.level, _hints);
  }

  void _showToast(String text, {Color color = Colors.black45}) {
    _toastTimer?.cancel();
    setState(() {
      _toast = text;
      _toastColor = color;
    });
    _toastTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  // ---------------- Kelime seçimi ----------------

  void _onSelectionChanged(List<int> path) {
    setState(() {
      _selection = path;
      _mode = path.isEmpty ? SelectMode.none : SelectMode.selecting;
    });
  }

  void _onSubmit(List<int> path) {
    if (path.length < 2) {
      setState(() {
        _selection = [];
        _mode = SelectMode.none;
      });
      return;
    }
    final word = path.map((i) => _board.letters[i]).join();
    for (final wi in _unfound) {
      final target = _board.words[wi];
      if (target.word != word) continue;
      if (target.path.toSet().containsAll(path)) {
        _markCorrect(wi, path);
      } else {
        _markWrong(path, 'Doğru kelime! Ama başka peteklerde ara');
      }
      return;
    }
    final already = _found.any((i) => _board.words[i].word == word);
    _markWrong(path, already ? '$word zaten bulundu' : null);
  }

  void _markCorrect(int wordIndex, List<int> path) {
    HapticFeedback.mediumImpact();
    _busy = true;
    setState(() {
      _selection = path;
      _mode = SelectMode.correct;
    });
    Future<void>.delayed(const Duration(milliseconds: 480), () {
      if (!mounted) return;
      setState(() {
        _found.add(wordIndex);
        _hints.remove(wordIndex);
        _selection = [];
        _mode = SelectMode.none;
        _busy = false;
      });
      _save();
      if (_found.length == _board.words.length) _completeLevel();
    });
  }

  void _markWrong(List<int> path, String? message) {
    HapticFeedback.heavyImpact();
    _busy = true;
    setState(() {
      _selection = path;
      _mode = SelectMode.wrong;
    });
    if (message != null) _showToast(message);
    _shake.forward(from: 0);
    Future<void>.delayed(const Duration(milliseconds: 520), () {
      if (!mounted) return;
      setState(() {
        _selection = [];
        _mode = SelectMode.none;
        _busy = false;
      });
    });
  }

  // ---------------- Jokerler ----------------

  bool _pay(int cost) {
    if (_busy || _unfound.isEmpty) return false;
    if (storage.coins < cost) {
      _showToast('Bu joker için $cost altın gerekli', color: AppColors.wrong);
      return false;
    }
    storage.setCoins(storage.coins - cost);
    return true;
  }

  /// Harf jokeri: bir kelimenin sıradaki harfini gösterir.
  void _letterJoker() {
    final candidates = _unfound;
    if (candidates.isEmpty || !_pay(letterJokerCost)) return;
    // Önce zaten ipucu açılmış kelimeye devam et
    final started = candidates.where((i) => _hints.containsKey(i)).toList();
    final wi = started.isNotEmpty
        ? started.first
        : candidates[_rng.nextInt(candidates.length)];
    final next = (_hints[wi] ?? 0) + 1;
    final target = _board.words[wi];
    if (next >= target.word.length) {
      _markCorrect(wi, target.path);
    } else {
      setState(() => _hints[wi] = next);
      _save();
    }
  }

  /// İlk harfler jokeri: bütün kelimelerin ilk harfini gösterir.
  void _firstLettersJoker() {
    final pending = _unfound.where((i) => (_hints[i] ?? 0) < 1).toList();
    if (pending.isEmpty) {
      _showToast('İlk harfler zaten açık');
      return;
    }
    if (!_pay(firstLettersJokerCost)) return;
    setState(() {
      for (final i in pending) {
        _hints[i] = 1;
      }
    });
    _save();
  }

  /// Kelime jokeri: bir kelimeyi tamamen bulur.
  void _wordJoker() {
    final candidates = _unfound;
    if (candidates.isEmpty || !_pay(wordJokerCost)) return;
    final wi = candidates[_rng.nextInt(candidates.length)];
    _markCorrect(wi, _board.words[wi].path);
  }

  // ---------------- Bölüm sonu ----------------

  Future<void> _completeLevel() async {
    _busy = true;
    final level = _board.level;
    HapticFeedback.heavyImpact();
    await storage.setLevel(level + 1);
    await storage.setCoins(storage.coins + levelReward);
    await storage.addRecentWords(_board.words.map((w) => w.word));
    await storage.clearLevel(level);
    await _wave.forward(from: 0);
    if (!mounted) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 350),
      transitionBuilder: (ctx, anim, _, child) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
        child: child,
      ),
      pageBuilder: (ctx, _, __) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.bgTop,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.gold, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🐝', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 8),
                const Text(
                  'Harika!',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Seviye $level tamamlandı\n+$levelReward altın',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 17),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Sonraki Seviye',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _loadLevel(level + 1));
  }

  // ---------------- Arayüz ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                children: [
                  _topBar(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _wordList(),
                  ),
                  SizedBox(height: 56, child: Center(child: _previewBar())),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: HexBoard(
                        board: _board,
                        foundCells: _foundCells,
                        hintCells: _hintCells,
                        selection: _selection,
                        mode: _mode,
                        enabled: !_busy,
                        shake: _shake,
                        wave: _wave,
                        onSelectionChanged: _onSelectionChanged,
                        onSubmit: _onSubmit,
                      ),
                    ),
                  ),
                  _jokerBar(),
                ],
              ),
            ),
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
              'SEVİYE ${_board.level}',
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

  Widget _wordList() {
    final order = List<int>.generate(_board.words.length, (i) => i)
      ..sort((a, b) {
        final la = _board.words[a].word.length;
        final lb = _board.words[b].word.length;
        return la != lb ? la.compareTo(lb) : a.compareTo(b);
      });
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [for (final i in order) _wordChip(i)],
    );
  }

  Widget _wordChip(int i) {
    final w = _board.words[i].word;
    final found = _found.contains(i);
    final shown = found ? w.length : (_hints[i] ?? 0);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: found ? AppColors.found : Colors.white10,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var k = 0; k < w.length; k++)
            Container(
              width: 20,
              height: 24,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: found ? Colors.transparent : Colors.white12,
                borderRadius: BorderRadius.circular(5),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Text(
                  k < shown ? w[k] : '',
                  key: ValueKey('$i-$k-${k < shown}'),
                  style: TextStyle(
                    color: found ? Colors.white : AppColors.hint,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _previewBar() {
    if (_selection.isNotEmpty) {
      final word = _selection.map((i) => _board.letters[i]).join();
      final color = switch (_mode) {
        SelectMode.correct => AppColors.correct,
        SelectMode.wrong => AppColors.wrong,
        _ => AppColors.selecting,
      };
      return AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          word,
          style: TextStyle(
            color: _mode == SelectMode.selecting ? AppColors.ink : Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
      );
    }
    if (_toast != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: _toastColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(_toast!, style: const TextStyle(color: Colors.white, fontSize: 15)),
      );
    }
    return Text(
      '${_found.length} / ${_board.words.length} kelime',
      style: const TextStyle(color: Colors.white70, fontSize: 15),
    );
  }

  Widget _jokerBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _jokerButton(Icons.lightbulb, 'Harf', letterJokerCost, _letterJoker),
          _jokerButton(Icons.looks_one, 'İlk Harfler', firstLettersJokerCost, _firstLettersJoker),
          _jokerButton(Icons.auto_fix_high, 'Kelime', wordJokerCost, _wordJoker),
        ],
      ),
    );
  }

  Widget _jokerButton(IconData icon, String label, int cost, VoidCallback onTap) {
    return Material(
      color: Colors.white12,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppColors.gold, size: 28),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.monetization_on, color: AppColors.gold, size: 13),
                  const SizedBox(width: 2),
                  Text('$cost',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
