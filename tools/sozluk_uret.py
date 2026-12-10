"""Tahtada istemeden oluşmaması gereken "anlamlı Türkçe kelimeler" listesini üretir.

Kaynaklar (ikisi de CC BY-SA):
- Vikisözlük Türkçe kelime listesi: https://github.com/mertemin/turkish-word-list
- OpenSubtitles 2018 Türkçe sıklık listesi: https://github.com/hermitdave/FrequencyWords
Vikisözlük'te olan VE en sık kullanılan ilk 15.000 kelime arasında bulunan, 3–8 harfli kelimeler alınır.
Kullanım: python3 tools/sozluk_uret.py VIKI_words.txt tr_50k.txt lib/dictionary.dart
"""
import re, sys

ALPHA = re.compile('^[A-ZÇĞİÖŞÜ]+$')
TOP = 15000


def tr_upper(s):
    return s.replace('i', 'İ').replace('ı', 'I').upper()


def main(wiki_path, freq_path, out):
    wik = set()
    for line in open(wiki_path, encoding='utf-8'):
        w = line.strip()
        if ' ' in w or '-' in w:
            continue
        W = tr_upper(w)
        if 3 <= len(W) <= 8 and ALPHA.match(W):
            wik.add(W)
    common = set()
    for i, line in enumerate(open(freq_path, encoding='utf-8')):
        if i >= TOP:
            break
        W = tr_upper(line.split()[0])
        if W in wik:
            common.add(W)
    words = sorted(common)
    lines = ['// tools/sozluk_uret.py ile üretildi. Kaynak: Vikisözlük + OpenSubtitles sıklık listesi (CC BY-SA).',
             '// Tahtada sorulan kelimeler dışında bu kelimelerin hiçbiri yan yana gelmez.',
             'const List<String> anlamliKelimeler = [']
    for i in range(0, len(words), 12):
        lines.append('  ' + ' '.join(f"'{w}'," for w in words[i:i + 12]))
    lines.append('];\n')
    open(out, 'w', encoding='utf-8').write('\n'.join(lines))
    print(len(words), 'kelime')


main(*sys.argv[1:4])
