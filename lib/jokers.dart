import 'package:flutter/material.dart';

/// Oyundaki 5 joker. Stokta varsa bedava kullanılır, yoksa çiple alınır.
enum Joker {
  harf('Harf', Icons.lightbulb, 20, 'Bir kelimenin sıradaki harfini gösterir'),
  fener('Fener', Icons.flashlight_on, 30, 'Bir kelimenin peteklerini 3 saniye aydınlatır'),
  ilk('İlk Harfler', Icons.looks_one, 40, 'Bütün kelimelerin ilk harfini gösterir'),
  yagmur('Harf Yağmuru', Icons.grain, 50, 'Üç farklı kelimeye birer harf yağdırır'),
  kelime('Kelime', Icons.auto_fix_high, 60, 'Bir kelimeyi tamamen bulur');

  const Joker(this.label, this.icon, this.cost, this.info);
  final String label;
  final IconData icon;
  final int cost;
  final String info;
}
