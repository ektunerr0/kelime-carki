import 'package:shared_preferences/shared_preferences.dart';

/// Oyuncunun ilerlemesini cihazda saklar.
class GameStorage {
  GameStorage._(this._prefs);
  final SharedPreferences _prefs;

  static Future<GameStorage> load() async =>
      GameStorage._(await SharedPreferences.getInstance());

  /// Oynanacak seviye (1'den başlar, sınırsız).
  int get level => _prefs.getInt('p_level') ?? 1;
  Future<void> setLevel(int value) => _prefs.setInt('p_level', value);

  int get coins => _prefs.getInt('p_coins') ?? 150;
  Future<void> setCoins(int value) => _prefs.setInt('p_coins', value);

  /// O anki seviyede bulunan kelimelerin sıra numaraları.
  Set<int> found(int level) => (_prefs.getStringList('p_found_$level') ?? const [])
      .map(int.parse)
      .toSet();
  Future<void> setFound(int level, Set<int> words) =>
      _prefs.setStringList('p_found_$level', words.map((e) => '$e').toList());

  /// Harf jokeriyle açılan harf sayıları: kelime no -> kaç harf.
  Map<int, int> hints(int level) {
    final out = <int, int>{};
    for (final s in _prefs.getStringList('p_hint_$level') ?? const <String>[]) {
      final parts = s.split(':');
      out[int.parse(parts[0])] = int.parse(parts[1]);
    }
    return out;
  }

  Future<void> setHints(int level, Map<int, int> hints) => _prefs.setStringList(
      'p_hint_$level', [for (final e in hints.entries) '${e.key}:${e.value}']);

  Future<void> clearLevel(int level) async {
    await _prefs.remove('p_found_$level');
    await _prefs.remove('p_hint_$level');
  }
}
