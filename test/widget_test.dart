import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelime_bulmaca/level.dart';

void main() {
  test('Tüm seviyeler geçerli ve harflerle yazılabilir', () {
    final raw = File('assets/levels.json').readAsStringSync();
    final levels = (jsonDecode(raw) as List)
        .map((e) => Level.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(levels, isNotEmpty);
    for (final level in levels) {
      for (final w in level.words) {
        final pool = List.of(level.letters);
        for (final ch in w.chars) {
          expect(pool.remove(ch), isTrue, reason: '${w.word} @ ${level.id}');
        }
        for (final key in w.cellKeys) {
          expect(level.cells.containsKey(key), isTrue);
        }
      }
    }
  });
}
