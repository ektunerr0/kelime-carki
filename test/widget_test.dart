import 'package:flutter_test/flutter_test.dart';
import 'package:kelime_bulmaca/board.dart';
import 'dart:io';

import 'package:kelime_bulmaca/daily_bonus.dart';
import 'package:kelime_bulmaca/instruments.dart';
import 'package:kelime_bulmaca/words.dart';

void main() {
  final all = [...kolayKelimeler, ...ortaKelimeler, ...zorKelimeler];

  test('Kelime havuzu: tekrar yok, en az 1300 kelime', () {
    expect(all.toSet().length, all.length);
    expect(all.length, greaterThanOrEqualTo(1300));
    for (final w in all) {
      expect(w.length, inInclusiveRange(3, 7), reason: w);
    }
  });

  test('300 bölüm üst üste: tahtalar geçerli, şekiller karışık, kaçak kelime yok', () {
    final recent = <String>[];
    var repeatsWithin50 = 0;
    var dirty = 0;
    final shapesSeen = <String>{};
    final sw = Stopwatch()..start();
    for (var level = 1; level <= 300; level++) {
      final b = Board.generate(level, exclude: recent.toSet(), seed: level * 31 + 7);
      final specs = LevelSpec.shapesFor(level).where((sp) => sp.rows == b.rows && sp.cols == b.cols).toList();
      expect(specs, isNotEmpty, reason: 'bilinmeyen şekil @ $level');
      expect(b.rows >= b.cols, isTrue, reason: 'yatay tahta @ $level');
      expect(b.cols >= 4, isTrue, reason: 'dar tahta @ $level');
      final minLen = specs.map((sp) => sp.minLen).reduce((a, c) => a < c ? a : c);
      final maxLen = specs.map((sp) => sp.maxLen).reduce((a, c) => a > c ? a : c);
      shapesSeen.add('${b.rows}x${b.cols}');
      final extra = b.extraWords();
      if (extra.isNotEmpty) {
        dirty++;
        // ignore: avoid_print
        print('Bölüm $level kaçak: $extra');
      }
      final covered = <int>{};
      final words = <String>{};
      final last50 = recent.length > 350 ? recent.sublist(recent.length - 350) : recent;
      for (final w in b.words) {
        expect(words.add(w.word), isTrue, reason: 'aynı tahtada tekrar @ $level');
        if (last50.contains(w.word)) repeatsWithin50++;
        expect(w.path.length, w.word.length);
        expect(w.word.length, inInclusiveRange(minLen, maxLen));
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

      // Kaydet / geri yükle aynı tahtayı vermeli
      final copy = Board.fromJson(b.toJson());
      expect(copy.letters, b.letters);

      recent.addAll(b.words.map((w) => w.word));
      if (recent.length > 700) recent.removeRange(0, recent.length - 700);
    }
    // ignore: avoid_print
    print('Tekrar (son ~50 bölüm): $repeatsWithin50 · kaçaklı tahta: $dirty/300 · '
        'şekiller: $shapesSeen · süre: ${sw.elapsedMilliseconds} ms');
    expect(dirty, lessThanOrEqualTo(6), reason: 'kaçak kelimeli tahta çok fazla');
    expect(shapesSeen.length, greaterThanOrEqualTo(5));
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('İlk 15 seviye sadece kolay kelimeler', () {
    final kolay = kolayKelimeler.toSet();
    for (var level = 1; level <= 15; level++) {
      for (final w in Board.generate(level).words) {
        expect(kolay.contains(w.word), isTrue, reason: '${w.word} @ $level');
      }
    }
  });

  test('20 enstrüman: görsel dosyası ve fotoğraf hakkı bilgisi var', () {
    expect(instruments.length, 20);
    for (final i in instruments) {
      expect(File(i.asset).existsSync(), isTrue, reason: i.asset);
      expect(i.credit, isNotEmpty, reason: i.id);
    }
    expect(stageOf(1), 1);
    expect(stageOf(30), 1);
    expect(stageOf(31), 2);
    expect(instrumentForStage(1)!.name, 'Bağlama');
  });

  test('Çarkıfelek dilimleri küçük ödüller', () {
    expect(wheelPrizes.length, 8);
    for (final p in wheelPrizes) {
      expect(p.chips <= 50, isTrue);
      expect(p.chips > 0 || p.joker != null, isTrue);
    }
  });
}
