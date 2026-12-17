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
import 'reward.dart';
import 'sfx.dart';
import 'shop_screen.dart';
import 'storage.dart';
import 'theme.dart';
import 'tiles.dart';
import 'widgets.dart';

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

  void _showToast(String text) {
    _toastTimer?.cancel();
    setState(() => _toast = text);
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
    Sfx.play('dogru');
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
    Sfx.play('yanlis');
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
    final go = await showGameDialog<String>(
      context,
      builder: (ctx) => GameDialogFrame(
        title: 'ÇİPİN YETMİYOR',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconBadge(icon: j.icon, size: 44),
                const SizedBox(width: 12),
                const ChipIcon(size: 30),
                const SizedBox(width: 4),
                Text('${j.cost}', style: display(26)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${j.label} jokeri için ${j.cost} çip gerekli. Kısa bir reklam izleyerek ya da mağazadan çip alabilirsin.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.3),
            ),
            const SizedBox(height: 16),
            RewardedButton(
              label: 'İzle  +${GameStorage.rewardedChips}',
              onPressed: () => Navigator.pop(ctx, 'ad'),
            ),
            const SizedBox(height: 10),
            CandyButton.label('Mağaza',
                width: double.infinity,
                icon: Icons.storefront_rounded,
                onTap: () => Navigator.pop(ctx, 'shop')),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç', style: TextStyle(color: Colors.white60, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (go == 'shop') _openShop();
    if (go == 'ad') {
      final ok = await watchAdForChips(GameStorage.rewardedChips);
      if (!mounted) return;
      setState(() {});
      _showToast(ok ? '+${GameStorage.rewardedChips} çip kazandın!' : 'Reklam tamamlanmadı');
    }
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
    Sfx.play('bonus', volume: 0.7);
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

    Sfx.play('kazandin');
    final doubled = await showGameDialog<bool>(
      context,
      dismissible: false,
      builder: (ctx) => WinDialog(level: level, reward: reward, stage: stageEnd ? stage : null),
    );
    if (!mounted) return;
    // İlk $adFreeLevels bölüm reklamsız. Oyuncu ödülü katlamak için zaten
    // reklam izlediyse ikinci reklam gösterilmez.
    if (doubled != true && !storage.starterBought && level > adFreeLevels) {
      await Ads.instance.showInterstitial();
    }
    if (!mounted) return;
    setState(() => _loadLevel(level + 1));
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
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Row(
        children: [
          RoundButton(
            icon: Icons.arrow_back_rounded,
            size: 42,
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text('Bölüm ${_board.level}', maxLines: 1, style: display(24))),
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        children: [
          Text('$stage. durak',
              style: const TextStyle(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          Expanded(child: GoldBar(value: done / levelsPerStage, height: 9)),
          const SizedBox(width: 8),
          const Icon(Icons.music_note_rounded, color: AppColors.goldLight, size: 16),
          Text(ins?.name ?? 'Bonus',
              style: const TextStyle(
                  color: AppColors.goldLight, fontSize: 13, fontWeight: FontWeight.w700)),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      decoration: panelDecoration(radius: 20),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 7,
        children: [for (final i in order) _wordChip(i)],
      ),
    );
  }

  Widget _wordChip(int i) {
    final w = _board.words[i].word;
    final found = _found.contains(i);
    final shown = found ? w.length : (_hints[i] ?? 0);
    const size = 22.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var k = 0; k < w.length; k++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
              child: LetterTile(
                key: ValueKey('$i-$k-${found ? 'f' : k < shown ? 'r' : 'e'}'),
                letter: k < shown ? w[k] : '',
                size: size,
                height: size * 1.1,
                radius: size * 0.22,
                fontScale: 0.68,
                kind: found
                    ? TileKind.green
                    : k < shown
                        ? TileKind.hint
                        : TileKind.empty,
              ),
            ),
          ),
      ],
    );
  }

  Widget _previewBar() {
    if (_selection.isNotEmpty) {
      final bad = _mode == SelectMode.wrong;
      final size = _selection.length > 8 ? 28.0 : 36.0;
      return Opacity(
        opacity: bad ? 0.75 : 1,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final i in _selection)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1.5),
                  child: LetterTile(
                    letter: _board.letters[i],
                    size: size,
                    kind: switch (_mode) {
                      SelectMode.correct => TileKind.green,
                      SelectMode.wrong => TileKind.cream,
                      _ => TileKind.gold,
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    }
    if (_toast != null) {
      return TweenAnimationBuilder<double>(
        key: ValueKey(_toast),
        tween: Tween(begin: 0.6, end: 1),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        builder: (context, v, child) => Transform.scale(scale: v, child: child),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.plumDeep.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold, width: 2),
          ),
          child: Text(_toast!,
              style: const TextStyle(
                  color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, height: 1.2)),
        ),
      );
    }
    return Text(
      '${_found.length} / ${_board.words.length} kelime',
      style: const TextStyle(
          color: AppColors.goldLight, fontSize: 16, fontWeight: FontWeight.w700),
    );
  }

  Widget _jokerBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
      child: Row(
        children: [for (final j in Joker.values) Expanded(child: _jokerButton(j))],
      ),
    );
  }

  Widget _jokerButton(Joker j) {
    final stock = storage.jokers(j.name);
    const sub = TextStyle(
        color: Color(0xFF8A5A2A), fontSize: 12, fontWeight: FontWeight.w700, height: 1.1);
    return Tooltip(
      message: j.info,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: CandyButton(
          onTap: () => _useJoker(j),
          color: CandyColor.cream,
          height: 64,
          radius: 16,
          padding: 4,
          sound: false,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconBadge(icon: j.icon, size: 26),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  j == Joker.yagmur ? 'Yağmur' : j.label,
                  maxLines: 1,
                  style: const TextStyle(
                      color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w800, height: 1.1),
                ),
              ),
              stock > 0
                  ? Text('$stock hak', style: sub)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const ChipIcon(size: 11),
                        const SizedBox(width: 2),
                        Text('${j.cost}', style: sub),
                      ],
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bölüm ve durak sonu penceresi. Ödül reklam izlenerek katlandıysa true döner.
class WinDialog extends StatefulWidget {
  const WinDialog({super.key, required this.level, required this.reward, this.stage});
  final int level;
  final int reward;

  /// Durak bittiyse durak numarası (enstrüman kazanılır), yoksa null.
  final int? stage;

  @override
  State<WinDialog> createState() => _WinDialogState();
}

class _WinDialogState extends State<WinDialog> with SingleTickerProviderStateMixin {
  bool _doubled = false;
  bool _watching = false;
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..forward();

  int get reward => widget.reward;

  @override
  void initState() {
    super.initState();
    for (var k = 0; k < 3; k++) {
      Future<void>.delayed(Duration(milliseconds: 250 + k * 220), () {
        if (mounted) Sfx.play('cip', volume: 0.8);
      });
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Future<void> _double() async {
    setState(() => _watching = true);
    final ok = await watchAdForChips(reward);
    if (!mounted) return;
    if (ok) Sfx.play('bonus');
    setState(() {
      _watching = false;
      _doubled = ok;
    });
  }

  Widget _star(int k, double size, double lift) {
    final t = ((_intro.value - (0.15 + k * 0.2)) / 0.35).clamp(0.0, 1.0);
    return Transform.translate(
      offset: Offset(0, lift),
      child: Transform.scale(
        scale: Curves.elasticOut.transform(t),
        child: Transform.rotate(angle: (1 - t) * -1.2, child: StarIcon(size: size)),
      ),
    );
  }

  /// Kazanılan enstrüman, dönerek büyür.
  Widget _prize(Instrument ins) => Column(
        children: [
          AnimatedBuilder(
            animation: _intro,
            builder: (context, child) {
              final t = Curves.elasticOut.transform(_intro.value);
              return Transform.scale(
                scale: 0.3 + 0.7 * t,
                child: Transform.rotate(angle: (1 - t) * -0.5, child: child),
              );
            },
            child: Container(
              width: 190,
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: AppColors.gold.withValues(alpha: 0.6), blurRadius: 28, spreadRadius: 2),
                ],
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.goldLight, width: 3),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: InstrumentImage(instrument: ins),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(ins.name, style: display(28)),
          const Text('koleksiyonuna eklendi!',
              style: TextStyle(color: AppColors.goldLight, fontSize: 15, fontWeight: FontWeight.w700)),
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
          style: const TextStyle(color: Colors.white70, fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        GoldBar(value: done / levelsPerStage),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final stage = widget.stage;
    final ins = stage == null ? null : instrumentForStage(stage);
    return Stack(
      children: [
        GameDialogFrame(
          title: stage == null ? 'BÖLÜM TAMAM!' : '$stage. DURAK TAMAM!',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ins != null)
                _prize(ins)
              else
                AnimatedBuilder(
                  animation: _intro,
                  builder: (context, _) => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [_star(0, 54, 6), _star(1, 74, -6), _star(2, 54, 6)],
                  ),
                ),
              if (stage != null && ins == null) ...[
                const SizedBox(height: 10),
                const Text('Bütün enstrümanları topladın!',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 17)),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                decoration: panelDecoration(radius: 18),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ChipIcon(size: 32),
                    const SizedBox(width: 8),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: (_doubled ? reward * 2 : reward).toDouble()),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => Text('+${v.round()}', style: display(30)),
                    ),
                  ],
                ),
              ),
              if (stage == null) ...[
                const SizedBox(height: 14),
                _stageProgress(widget.level + 1),
              ],
              if (!_doubled && !_watching) ...[
                const SizedBox(height: 16),
                RewardedButton(label: 'İzle, ödülü 2 katına çıkar', onPressed: _double),
              ],
              if (_doubled) ...[
                const SizedBox(height: 10),
                const Text('Ödül 2 katına çıktı!',
                    style: TextStyle(
                        color: AppColors.goldLight, fontSize: 16, fontWeight: FontWeight.w800)),
              ],
              const SizedBox(height: 14),
              CandyButton.label(
                'Bölüm ${widget.level + 1}',
                width: double.infinity,
                fontSize: 22,
                icon: Icons.arrow_forward_rounded,
                onTap: _watching ? null : () => Navigator.pop(context, _doubled),
              ),
            ],
          ),
        ),
        const Positioned.fill(child: Confetti()),
      ],
    );
  }
}
