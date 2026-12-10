import 'dart:math' as math;

import 'dictionary.dart';
import 'words.dart';

/// Bir kelime ve tahtadaki petek yolu (hücre indeksleri, sırayla).
class BoardWord {
  BoardWord(this.word, this.path);
  final String word;
  final List<int> path;
}

/// Bir tahta şekli: satır × sütun ve kelime uzunluk aralığı.
class LevelSpec {
  const LevelSpec(this.rows, this.cols, this.minLen, this.maxLen);
  final int rows;
  final int cols;
  final int minLen;
  final int maxLen;

  /// Bölüme göre kullanılabilecek şekiller. Her bölümde bunlardan biri rastgele
  /// seçilir: kare, yatık ve dik dikdörtgenler karışık gelir (en fazla 30 petek).
  static List<LevelSpec> shapesFor(int level) {
    if (level <= 3) {
      return const [LevelSpec(3, 4, 3, 4), LevelSpec(4, 3, 3, 4), LevelSpec(3, 5, 3, 5), LevelSpec(5, 3, 3, 5)];
    }
    if (level <= 10) {
      return const [
        LevelSpec(4, 4, 3, 5), LevelSpec(3, 6, 3, 5), LevelSpec(5, 3, 3, 5),
        LevelSpec(4, 5, 3, 5), LevelSpec(5, 4, 3, 5),
      ];
    }
    if (level <= 25) {
      return const [
        LevelSpec(4, 5, 3, 5), LevelSpec(5, 4, 3, 5), LevelSpec(5, 5, 3, 6),
        LevelSpec(4, 6, 3, 6), LevelSpec(6, 4, 4, 6), LevelSpec(6, 3, 3, 5),
      ];
    }
    if (level <= 60) {
      return const [
        LevelSpec(5, 5, 3, 6), LevelSpec(4, 6, 3, 6), LevelSpec(6, 4, 4, 6),
        LevelSpec(7, 4, 4, 6), LevelSpec(6, 5, 4, 6), LevelSpec(5, 6, 4, 6),
      ];
    }
    return const [
      LevelSpec(6, 5, 4, 6), LevelSpec(5, 6, 4, 6), LevelSpec(7, 4, 5, 7),
      LevelSpec(7, 4, 4, 6), LevelSpec(6, 4, 4, 6), LevelSpec(5, 5, 4, 7),
    ];
  }
}

/// Tahtada istemeden oluşan kelimeleri bulmak için harf ağacı.
class _Trie {
  final Map<int, _Trie> next = {};
  String? word;
}

/// Altıgen (bal peteği) tahta. Satırlar "tek satır sağa kaydırılmış" düzende.
class Board {
  Board({
    required this.level,
    required this.rows,
    required this.cols,
    required this.letters,
    required this.words,
  });

  final int level;
  final int rows;
  final int cols;
  final List<String> letters;
  final List<BoardWord> words;

  int get cellCount => rows * cols;

  static List<int> neighborsOf(int index, int rows, int cols) {
    final r = index ~/ cols;
    final c = index % cols;
    final deltas = r.isOdd
        ? const [[0, -1], [0, 1], [-1, 0], [-1, 1], [1, 0], [1, 1]]
        : const [[0, -1], [0, 1], [-1, -1], [-1, 0], [1, -1], [1, 0]];
    final out = <int>[];
    for (final d in deltas) {
      final nr = r + d[0];
      final nc = c + d[1];
      if (nr >= 0 && nr < rows && nc >= 0 && nc < cols) out.add(nr * cols + nc);
    }
    return out;
  }

  bool isAdjacent(int a, int b) => neighborsOf(a, rows, cols).contains(b);

  Map<String, dynamic> toJson() => {
        'level': level,
        'rows': rows,
        'cols': cols,
        'words': [
          for (final w in words) {'w': w.word, 'p': w.path},
        ],
      };

  factory Board.fromJson(Map<String, dynamic> j) {
    final rows = j['rows'] as int;
    final cols = j['cols'] as int;
    final words = [
      for (final e in j['words'] as List)
        BoardWord(
          (e as Map<String, dynamic>)['w'] as String,
          (e['p'] as List).cast<int>(),
        ),
    ];
    final letters = List<String>.filled(rows * cols, '');
    for (final bw in words) {
      for (var i = 0; i < bw.path.length; i++) {
        letters[bw.path[i]] = bw.word[i];
      }
    }
    return Board(
      level: j['level'] as int,
      rows: rows,
      cols: cols,
      letters: letters,
      words: words,
    );
  }

  /// Seviyeye göre kullanılacak kelimeler: önce kolay, sonra orta, sonra zor.
  static List<String> poolFor(int level) {
    if (level <= 15) return kolayKelimeler;
    if (level <= 50) return [...kolayKelimeler, ...ortaKelimeler];
    return [...kolayKelimeler, ...ortaKelimeler, ...zorKelimeler];
  }

  static _Trie? _trieCache;

  /// Anlamlı kelimeler: yaygın Türkçe kelimeler + oyunun bütün kelime havuzu.
  static _Trie get _trie {
    final cached = _trieCache;
    if (cached != null) return cached;
    final root = _Trie();
    for (final w in [...anlamliKelimeler, ...kolayKelimeler, ...ortaKelimeler, ...zorKelimeler]) {
      var t = root;
      for (final c in w.codeUnits) {
        t = t.next.putIfAbsent(c, () => _Trie());
      }
      t.word = w;
    }
    return _trieCache = root;
  }

  /// Sorulan kelimeler dışında tahtada yan yana okunabilen anlamlı kelimeler.
  /// Sorulan bir kelime kendi yolundan başka bir yoldan okunabiliyorsa o da sayılır.
  Set<String> extraWords() => _extraWords(rows, cols, letters, {
        for (final w in words) w.word: w.path.toSet(),
      }).keys.toSet();

  /// Kaçak kelime -> geçtiği petekler.
  static Map<String, Set<int>> _extraWords(
    int rows,
    int cols,
    List<String> letters,
    Map<String, Set<int>> targets,
  ) {
    final n = rows * cols;
    final nbrs = [for (var i = 0; i < n; i++) neighborsOf(i, rows, cols)];
    final codes = [for (final l in letters) l.isEmpty ? 0 : l.codeUnitAt(0)];
    final found = <String, Set<int>>{};
    final path = <int>[];
    final inPath = List<bool>.filled(n, false);

    void dfs(int i, _Trie node) {
      final nx = node.next[codes[i]];
      if (nx == null) return;
      path.add(i);
      inPath[i] = true;
      final w = nx.word;
      if (w != null) {
        final t = targets[w];
        if (t == null || t.length != path.length || !path.every(t.contains)) {
          found.putIfAbsent(w, () => <int>{}).addAll(path);
        }
      }
      for (final j in nbrs[i]) {
        if (!inPath[j]) dfs(j, nx);
      }
      path.removeLast();
      inPath[i] = false;
    }

    final root = _trie;
    for (var i = 0; i < n; i++) {
      dfs(i, root);
    }
    return found;
  }

  /// Bölüm için rastgele bir tahta üretir.
  /// - Şekil, bölüme uygun şekiller arasından rastgele seçilir.
  /// - 1. aşama: sorulan kelimeler dışında yan yana anlamlı kelime kalmayana kadar
  ///   kaçak kelimenin geçtiği peteklerdeki kelimeler değiştirilir / ters çevrilir.
  /// - 2. aşama: tahta temizken, yakın zamanda çıkmış ([exclude]) kelimeler
  ///   taze kelimelerle değiştirilir (temizlik bozulmadan).
  static Board generate(int level, {Set<String> exclude = const {}, int? seed}) {
    final shapes = LevelSpec.shapesFor(level);
    final buckets = _bucket(poolFor(level));
    final rng = math.Random(seed ?? level * 100003 + 17);

    Board? best;
    var bestScore = 1 << 30;
    for (var restart = 0; restart < 16; restart++) {
      final spec = shapes[rng.nextInt(shapes.length)];
      List<List<int>>? paths;
      for (var t = 0; t < 20 && paths == null; t++) {
        paths = _partition(spec, rng);
      }
      if (paths == null) continue;

      // Başlangıç kelimeleri: mümkünse taze kelimeler
      final words = <BoardWord>[];
      final used = <String>{};
      for (final p in paths) {
        final all = buckets[p.length]!.where((w) => !used.contains(w)).toList();
        final fresh = all.where((w) => !exclude.contains(w)).toList();
        final pick = fresh.isNotEmpty ? fresh : all;
        final w = pick[rng.nextInt(pick.length)];
        used.add(w);
        words.add(BoardWord(w, rng.nextBool() ? p : p.reversed.toList()));
      }
      final owner = List<int>.filled(spec.rows * spec.cols, 0);
      for (var k = 0; k < words.length; k++) {
        for (final x in words[k].path) {
          owner[x] = k;
        }
      }

      final letters = List<String>.filled(spec.rows * spec.cols, '');
      Map<String, Set<int>> check() {
        for (final bw in words) {
          for (var i = 0; i < bw.path.length; i++) {
            letters[bw.path[i]] = bw.word[i];
          }
        }
        return _extraWords(spec.rows, spec.cols, letters, {
          for (final bw in words) bw.word: bw.path.toSet(),
        });
      }

      // 1. aşama: kaçak kelimeleri sıfırla
      var extra = check();
      for (var it = 0; it < 700 && extra.isNotEmpty; it++) {
        final cells = <int>{for (final c in extra.values) ...c};
        final involved = {for (final x in cells) owner[x]}.toList();
        final k = rng.nextDouble() < 0.85
            ? involved[rng.nextInt(involved.length)]
            : rng.nextInt(words.length);
        final old = words[k];
        if (rng.nextDouble() < 0.2) {
          words[k] = BoardWord(old.word, old.path.reversed.toList());
        } else {
          final inUse = {for (final w in words) w.word};
          final all = buckets[old.path.length]!.where((w) => !inUse.contains(w)).toList();
          if (all.isEmpty) continue;
          final fresh = all.where((w) => !exclude.contains(w)).toList();
          final pick = (fresh.isNotEmpty && rng.nextBool()) ? fresh : all;
          words[k] = BoardWord(pick[rng.nextInt(pick.length)], old.path);
        }
        final next = check();
        if (next.length <= extra.length) {
          extra = next;
        } else {
          words[k] = old;
          check();
        }
      }

      // 2. aşama: temiz tahtada tekrar eden kelimeleri tazele
      if (extra.isEmpty && exclude.isNotEmpty) {
        for (var it = 0; it < 250; it++) {
          final repeated = [
            for (var k = 0; k < words.length; k++)
              if (exclude.contains(words[k].word)) k,
          ];
          if (repeated.isEmpty) break;
          final k = repeated[rng.nextInt(repeated.length)];
          final old = words[k];
          final inUse = {for (final w in words) w.word};
          final fresh = buckets[old.path.length]!
              .where((w) => !inUse.contains(w) && !exclude.contains(w))
              .toList();
          if (fresh.isEmpty) break;
          words[k] = BoardWord(
            fresh[rng.nextInt(fresh.length)],
            rng.nextDouble() < 0.7 ? old.path : old.path.reversed.toList(),
          );
          if (check().isNotEmpty) {
            words[k] = old;
            check();
          }
        }
      }

      final repeats = words.where((w) => exclude.contains(w.word)).length;
      final score = extra.length * 1000 + repeats;
      if (score < bestScore) {
        bestScore = score;
        best = Board(
          level: level,
          rows: spec.rows,
          cols: spec.cols,
          letters: List.of(letters),
          words: List.of(words),
        );
      }
      if (bestScore < 1000 && (repeats == 0 || restart >= 2)) break;
    }
    if (best == null) throw StateError('Bölüm $level için tahta üretilemedi');
    return best;
  }

  static Map<int, List<String>> _bucket(List<String> words) {
    final out = <int, List<String>>{};
    for (final w in words) {
      out.putIfAbsent(w.length, () => []).add(w);
    }
    return out;
  }

  /// Tahtadaki tüm hücreleri, uzunluğu minLen..maxLen olan komşu yollara böler.
  static List<List<int>>? _partition(LevelSpec s, math.Random rng) {
    final n = s.rows * s.cols;
    final owner = List<int>.filled(n, -1);
    final nbrs = [for (var i = 0; i < n; i++) neighborsOf(i, s.rows, s.cols)];
    final paths = <List<int>>[];
    var budget = 4000;

    bool componentsOk() {
      final seen = List<bool>.filled(n, false);
      for (var i = 0; i < n; i++) {
        if (owner[i] != -1 || seen[i]) continue;
        var size = 0;
        final stack = [i];
        seen[i] = true;
        while (stack.isNotEmpty) {
          final x = stack.removeLast();
          size++;
          for (final y in nbrs[x]) {
            if (owner[y] == -1 && !seen[y]) {
              seen[y] = true;
              stack.add(y);
            }
          }
        }
        if (size < s.minLen) return false;
      }
      return true;
    }

    List<int>? randomPath(int start, int len) {
      final path = [start];
      final used = {start};
      var steps = 0;
      bool dfs() {
        if (path.length == len) return true;
        if (++steps > 150) return false;
        final options = nbrs[path.last]
            .where((x) => owner[x] == -1 && !used.contains(x))
            .toList()
          ..shuffle(rng);
        for (final x in options) {
          path.add(x);
          used.add(x);
          if (dfs()) return true;
          path.removeLast();
          used.remove(x);
        }
        return false;
      }

      return dfs() ? path : null;
    }

    bool solve() {
      if (--budget < 0) return false;
      var best = -1;
      var bestDeg = 99;
      var remaining = 0;
      for (var i = 0; i < n; i++) {
        if (owner[i] != -1) continue;
        remaining++;
        final deg = nbrs[i].where((x) => owner[x] == -1).length;
        if (deg < bestDeg || (deg == bestDeg && rng.nextBool())) {
          best = i;
          bestDeg = deg;
        }
      }
      if (best == -1) return true;
      if (!componentsOk()) return false;

      final lengths = <int>[
        for (var l = s.minLen; l <= s.maxLen; l++)
          if (l == remaining || remaining - l >= s.minLen) l,
      ]..shuffle(rng);
      for (final len in lengths) {
        for (var t = 0; t < 3; t++) {
          final p = randomPath(best, len);
          if (p == null) break;
          for (final x in p) {
            owner[x] = paths.length;
          }
          paths.add(p);
          if (solve()) return true;
          paths.removeLast();
          for (final x in p) {
            owner[x] = -1;
          }
        }
      }
      return false;
    }

    return solve() ? paths : null;
  }
}
