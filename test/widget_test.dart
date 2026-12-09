import 'package:flutter_test/flutter_test.dart';
import 'package:kelime_bulmaca/board.dart';
import 'package:kelime_bulmaca/words.dart';

void main() {
  test('Kelime havuzunda tekrar yok', () {
    expect(kelimeHavuzu.toSet().length, kelimeHavuzu.length);
  });

  test('İlk 300 seviye geçerli petek tahtası üretir', () {
    for (var level = 1; level <= 300; level++) {
      final b = Board.generate(level);
      final spec = LevelSpec.of(level);
      final covered = <int>{};
      final words = <String>{};
      for (final w in b.words) {
        expect(words.add(w.word), isTrue, reason: 'tekrar kelime @ $level');
        expect(w.path.length, w.word.length);
        expect(w.word.length, inInclusiveRange(spec.minLen, spec.maxLen));
        for (var i = 0; i < w.path.length; i++) {
          expect(b.letters[w.path[i]], w.word[i]);
          expect(covered.add(w.path[i]), isTrue, reason: 'çakışan hücre @ $level');
          if (i > 0) {
            expect(b.isAdjacent(w.path[i - 1], w.path[i]), isTrue,
                reason: 'komşu değil @ $level');
          }
        }
      }
      expect(covered.length, b.cellCount, reason: 'boş hücre @ $level');
    }
  });

  test('Aynı seviye her seferinde aynı tahtayı verir', () {
    final a = Board.generate(42);
    final b = Board.generate(42);
    expect(a.letters, b.letters);
  });
}
