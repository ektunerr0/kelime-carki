import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class WordPlacement {
  WordPlacement({
    required this.word,
    required this.row,
    required this.col,
    required this.horizontal,
  });

  final String word;
  final int row;
  final int col;
  final bool horizontal;

  List<String> get chars => word.split('');

  /// Hücre anahtarları: "satır,sütun"
  List<String> get cellKeys => [
        for (var i = 0; i < chars.length; i++)
          horizontal ? '$row,${col + i}' : '${row + i},$col',
      ];

  factory WordPlacement.fromJson(Map<String, dynamic> j) => WordPlacement(
        word: j['word'] as String,
        row: j['row'] as int,
        col: j['col'] as int,
        horizontal: j['dir'] == 'H',
      );
}

class Level {
  Level({
    required this.id,
    required this.letters,
    required this.rows,
    required this.cols,
    required this.words,
  }) : cells = _buildCells(words);

  final int id;
  final List<String> letters;
  final int rows;
  final int cols;
  final List<WordPlacement> words;

  /// "satır,sütun" -> harf
  final Map<String, String> cells;

  static Map<String, String> _buildCells(List<WordPlacement> words) {
    final map = <String, String>{};
    for (final w in words) {
      final keys = w.cellKeys;
      final chars = w.chars;
      for (var i = 0; i < keys.length; i++) {
        map[keys[i]] = chars[i];
      }
    }
    return map;
  }

  WordPlacement? find(String word) {
    for (final w in words) {
      if (w.word == word) return w;
    }
    return null;
  }

  factory Level.fromJson(Map<String, dynamic> j) => Level(
        id: j['id'] as int,
        letters: (j['letters'] as List).cast<String>(),
        rows: j['rows'] as int,
        cols: j['cols'] as int,
        words: (j['words'] as List)
            .map((e) => WordPlacement.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class LevelRepo {
  static List<Level>? _cache;

  static Future<List<Level>> load() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/levels.json');
    final list = jsonDecode(raw) as List;
    _cache = list
        .map((e) => Level.fromJson(e as Map<String, dynamic>))
        .toList();
    return _cache!;
  }
}
