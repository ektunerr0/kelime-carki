import 'package:shared_preferences/shared_preferences.dart';

/// Oyuncunun ilerlemesini cihazda saklar.
class GameStorage {
  GameStorage._(this._prefs);
  final SharedPreferences _prefs;

  static Future<GameStorage> load() async =>
      GameStorage._(await SharedPreferences.getInstance());

  /// Oynanabilen en yüksek seviye numarası (1'den başlar).
  int get unlocked => _prefs.getInt('unlocked') ?? 1;
  Future<void> setUnlocked(int value) => _prefs.setInt('unlocked', value);

  int get coins => _prefs.getInt('coins') ?? 100;
  Future<void> setCoins(int value) => _prefs.setInt('coins', value);

  Set<String> revealed(int levelId) =>
      (_prefs.getStringList('rev_$levelId') ?? const <String>[]).toSet();

  Future<void> setRevealed(int levelId, Set<String> cells) =>
      _prefs.setStringList('rev_$levelId', cells.toList());

  Future<void> clearRevealed(int levelId) => _prefs.remove('rev_$levelId');
}
