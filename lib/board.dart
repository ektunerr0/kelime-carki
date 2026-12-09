import 'dart:math' as math;

import 'words.dart';

/// Bir kelime ve tahtadaki petek yolu (hücre indeksleri, sırayla).
class BoardWord {
  BoardWord(this.word, this.path);
  final String word;
  final List<int> path;
}

/// Seviyenin tahta boyutu ve kelime uzunlukları.
class LevelSpec {
  const LevelSpec(this.rows, this.cols, this.minLen, this.maxLen);
  final int rows;
  final int cols;
  final int minLen;
  final int maxLen;

  static LevelSpec of(int level) {
    if (level <= 3) return const LevelSpec(3, 4, 3, 4);
    if (level <= 7) return const LevelSpec(4, 4, 3, 5);
    if (level <= 12) return const LevelSpec(5, 4, 3, 5);
    if (level <= 20) return const LevelSpec(5, 5, 3, 6);
    if (level <= 35) return const LevelSpec(6, 5, 4, 6);
    return const LevelSpec(6, 6, 4, 7);
  }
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

  /// Seviye numarasından her seferinde aynı ama rastgele görünen bir tahta üretir.
  static Board generate(int level) {
    final spec = LevelSpec.of(level);
    final buckets = <int, List<String>>{};
    for (final w in kelimeHavuzu) {
      buckets.putIfAbsent(w.length, () => []).add(w);
    }
    for (var attempt = 0; attempt < 500; attempt++) {
      final rng = math.Random(level * 100003 + attempt * 7919 + 17);
      final paths = _partition(spec, rng);
      if (paths == null) continue;
      final words = _pickWords(paths, buckets, rng);
      if (words == null) continue;
      final letters = List<String>.filled(spec.rows * spec.cols, '');
      for (final bw in words) {
        for (var i = 0; i < bw.path.length; i++) {
          letters[bw.path[i]] = bw.word[i];
        }
      }
      return Board(
        level: level,
        rows: spec.rows,
        cols: spec.cols,
        letters: letters,
        words: words,
      );
    }
    throw StateError('Seviye $level için tahta üretilemedi');
  }

  static List<BoardWord>? _pickWords(
    List<List<int>> paths,
    Map<int, List<String>> buckets,
    math.Random rng,
  ) {
    final used = <String>{};
    final out = <BoardWord>[];
    for (final p in paths) {
      final pool = (buckets[p.length] ?? const <String>[])
          .where((w) => !used.contains(w))
          .toList();
      if (pool.isEmpty) return null;
      final w = pool[rng.nextInt(pool.length)];
      used.add(w);
      final path = rng.nextBool() ? p : p.reversed.toList();
      out.add(BoardWord(w, path));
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
