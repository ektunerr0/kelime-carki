import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ads.dart';
import 'app.dart';
import 'board.dart';
import 'collection_screen.dart';
import 'hex_board.dart';
import 'instruments.dart';
import 'jokers.dart';
import 'shop_screen.dart';
import 'storage.dart';
import 'theme.dart';

const int levelReward = 20;
const int stageReward = 200;

/// İlk bu kadar bölümde hiç reklam gösterilmez.
const int adFreeLevels = 5;

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  final _rng = math.Random();
  late Board _board;
  Set<int> _found = {};
  Map<int, int> _hints = {};
  Set<int> _spotlight = {};
  List<int> _selection = [];
  SelectMode _mode = SelectMode.none;
  bool _busy = false;
  String? _toast;
  Color _toastColor = Colors.black45;
  Timer? _toastTimer;
  Timer? _spotTimer;

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  GameStorage get storage => appStorage;

  @override
  void initState() {
    super.initState();
    _loadLevel(storage.level);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _spotTimer?.cancel();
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
      // Yeni tahta: son bölümlerde çıkan kelimeler tekrar gelmesin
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
    _spotlight = {};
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
    _toastTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  Future<void> _openShop() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ShopScreen()));
    if (mounted) setState(() {});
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

  /// Jokeri öde: stokta varsa stoktan, yoksa çipten. Yetmezse mağazayı önerir.
  Future<bool> _pay(Joker j) async {
    if (_busy || _unfound.isEmpty) return false;
    if (storage.jokers(j.name) > 0) {
      await storage.addJoker(j.name, -1);
      return true;
    }
    if (storage.chips < j.cost) {
      _notEnoughChips(j);
      return false;
    }
    await storage.setChips(storage.chips - j.cost);
    return true;
  }

  Future<void> _notEnoughChips(Joker j) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgTop,
        title: const Text('Çipin yetmiyor', textAlign: TextAlign.center),
        content: Text(
          '${j.label} jokeri için ${j.cost} çip gerekli.\nMağazadan çip alabilirsin.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.ink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Mağaza'),
          ),
        ],
      ),
    );
    if (go == true) _openShop();
  }

  Future<void> _useJoker(Joker j) async {
    if (j == Joker.ilk && _unfound.every((i) => (_hints[i] ?? 0) >= 1)) {
      _showToast('İlk harfler zaten açık');
      return;
    }
    if (j == Joker.fener && _spotlight.isNotEmpty) return;
    if (!await _pay(j)) return;
    if (!mounted) return;
    HapticFeedback.lightImpact();
    switch (j) {
      case Joker.harf:
        _revealNextLetter(_pickWordForHint());
      case Joker.ilk:
        setState(() {
          for (final i in _unfound) {
            if ((_hints[i] ?? 0) < 1) _hints[i] = 1;
          }
        });
        _save();
      case Joker.kelime:
        {
          final list = _unfound;
          final wi = list[_rng.nextInt(list.length)];
          _markCorrect(wi, _board.words[wi].path);
        }
      case Joker.fener:
        {
          final list = _unfound;
          final wi = list[_rng.nextInt(list.length)];
          setState(() => _spotlight = _board.words[wi].path.toSet());
          _spotTimer?.cancel();
          _spotTimer = Timer(const Duration(seconds: 3), () {
            if (mounted) setState(() => _spotlight = {});
          });
        }
      case Joker.yagmur:
        {
          final list = List.of(_unfound)..shuffle(_rng);
          for (final wi in list.take(3)) {
            _revealNextLetter(wi);
          }
        }
    }
    setState(() {});
  }

  int _pickWordForHint() {
    final candidates = _unfound;
    final started = candidates.where((i) => _hints.containsKey(i)).toList();
    return started.isNotEmpty ? started.first : candidates[_rng.nextInt(candidates.length)];
  }

  void _revealNextLetter(int wi) {
    final target = _board.words[wi];
    final next = (_hints[wi] ?? 0) + 1;
    if (next >= target.word.length) {
      _markCorrect(wi, target.path);
    } else {
      setState(() => _hints[wi] = next);
      _save();
    }
  }

  // ---------------- Bölüm sonu ----------------

  Future<void> _completeLevel() async {
    _busy = true;
    final level = _board.level;
    final stageEnd = level % levelsPerStage == 0;
    final stage = stageOf(level);
    final reward = levelReward + (stageEnd ? stageReward : 0);
    HapticFeedback.heavyImpact();
    await storage.setLevel(level + 1);
    await storage.setChips(storage.chips + reward);
    await storage.addRecentWords(_board.words.map((w) => w.word));
    await storage.clearLevel(level);
    await _wave.forward(from: 0);
    if (!mounted) return;
    setState(() {});

    if (stageEnd) {
      await _showStageReward(stage);
    } else {
      await _showLevelDone(level, reward);
    }
    if (!mounted) return;
    // İlk $adFreeLevels bölüm reklamsız
    if (!storage.starterBought && level > adFreeLevels) await Ads.instance.showInterstitial();
    if (!mounted) return;
    setState(() => _loadLevel(level + 1));
  }

  Future<void> _showLevelDone(int level, int reward) {
    return _popup(
      children: [
        const Text('🐝', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 8),
        const Text('Harika!',
            style: TextStyle(color: AppColors.gold, fontSize: 30, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text('Bölüm $level tamamlandı', style: const TextStyle(color: Colors.white, fontSize: 17)),
        const SizedBox(height: 10),
        _rewardRow(reward),
        const SizedBox(height: 14),
        _stageProgress(level + 1),
      ],
      button: 'Sonraki Bölüm',
    );
  }

  Future<void> _showStageReward(int stage) {
    final ins = instrumentForStage(stage);
    return _popup(
      children: [
        Text('$stage. DURAK TAMAMLANDI!',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.gold, fontSize: 22, fontWeight: FontWeight.w900)),
        const SizedBox(height: 14),
        if (ins != null) ...[
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1200),
            curve: Curves.elasticOut,
            builder: (context, t, child) => Transform.scale(
              scale: 0.3 + 0.7 * t,
              child: Transform.rotate(angle: (1 - t) * -0.5, child: child),
            ),
            child: Container(
              width: 210,
              height: 230,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: AppColors.gold.withValues(alpha: 0.7), blurRadius: 30, spreadRadius: 4),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: InstrumentImage(instrument: ins),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(ins.name,
              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
          const Text('koleksiyonuna eklendi!', style: TextStyle(color: Colors.white70, fontSize: 15)),
        ] else
          const Text('Bütün enstrümanları topladın! 🏆',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 18)),
        const SizedBox(height: 12),
        _rewardRow(levelReward + stageReward),
      ],
      button: 'Devam',
    );
  }

  Widget _rewardRow(int chips) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ChipIcon(size: 26),
          const SizedBox(width: 6),
          Text('+$chips çip',
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
        ],
      );

  Widget _stageProgress(int nextLevel) {
    final stage = stageOf(nextLevel);
    final done = (nextLevel - 1) % levelsPerStage;
    final ins = instrumentForStage(stage);
    return Column(
      children: [
        Text(
          ins == null ? '$stage. durak: $done / $levelsPerStage' : '${ins.name} için: $done / $levelsPerStage',
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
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
      ],
    );
  }

  Future<void> _popup({required List<Widget> children, required String button}) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 350),
      transitionBuilder: (ctx, anim, _, child) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: child,
      ),
      pageBuilder: (ctx, _, __) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 310,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.bgTop,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.gold, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...children,
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(button, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- Arayüz ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      children: [
                        _topBar(),
                        _stageBar(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                          child: _wordList(),
                        ),
                        SizedBox(height: 52, child: Center(child: _previewBar())),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                            child: HexBoard(
                              board: _board,
                              foundCells: _foundCells,
                              hintCells: _hintCells,
                              spotlight: _spotlight,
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
              if (_board.level > adFreeLevels) const AdBanner(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 8, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Text(
              'BÖLÜM ${_board.level}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ),
          ChipCounter(chips: storage.chips, onTap: _openShop),
        ],
      ),
    );
  }

  Widget _stageBar() {
    final level = _board.level;
    final stage = stageOf(level);
    final done = (level - 1) % levelsPerStage;
    final ins = instrumentForStage(stage);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Text('$stage. Durak', style: const TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: done / levelsPerStage,
                minHeight: 6,
                backgroundColor: Colors.white12,
                color: AppColors.gold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.music_note, color: AppColors.gold, size: 14),
          Text(ins?.name ?? 'Bonus',
              style: const TextStyle(color: AppColors.gold, fontSize: 12, fontWeight: FontWeight.w700)),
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
                transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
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
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22)),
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
        decoration: BoxDecoration(color: _toastColor, borderRadius: BorderRadius.circular(20)),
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
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
      child: Row(
        children: [for (final j in Joker.values) Expanded(child: _jokerButton(j))],
      ),
    );
  }

  Widget _jokerButton(Joker j) {
    final stock = storage.jokers(j.name);
    return Tooltip(
      message: j.info,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: Colors.white12,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _useJoker(j),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(j.icon, color: AppColors.gold, size: 26),
                        const SizedBox(height: 2),
                        FittedBox(
                          child: Text(j.label, style: const TextStyle(color: Colors.white, fontSize: 11)),
                        ),
                        const SizedBox(height: 2),
                        stock > 0
                            ? const Text('BEDAVA',
                                style: TextStyle(
                                    color: AppColors.correct, fontSize: 10, fontWeight: FontWeight.w900))
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const ChipIcon(size: 12),
                                  const SizedBox(width: 3),
                                  Text('${j.cost}',
                                      style: const TextStyle(color: Colors.white70, fontSize: 11)),
                                ],
                              ),
                      ],
                    ),
                  ),
                ),
                if (stock > 0)
                  Positioned(
                    right: -2,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.correct,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('$stock',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
