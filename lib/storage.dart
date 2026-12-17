import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'board.dart';

/// Oyuncunun ilerlemesini cihazda saklar.
class GameStorage {
  GameStorage._(this._prefs);
  final SharedPreferences _prefs;

  static Future<GameStorage> load() async {
    final s = GameStorage._(await SharedPreferences.getInstance());
    await s._touchClock();
    return s;
  }

  // ---- Saat hilesine karşı: görülen en ileri zamanı sakla ----
  int get _lastSeen => _prefs.getInt('p_last_seen') ?? 0;
  Future<void> _touchClock() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now > _lastSeen) await _prefs.setInt('p_last_seen', now);
  }

  /// Telefonun saati daha önce görülen zamandan 1 saatten fazla geri alınmışsa true.
  bool get clockMovedBack =>
      DateTime.now().millisecondsSinceEpoch < _lastSeen - const Duration(hours: 1).inMilliseconds;

  // ---- Ayarlar ----
  bool get soundOn => _prefs.getBool('p_sound') ?? true;
  Future<void> setSoundOn(bool v) => _prefs.setBool('p_sound', v);

  // ---- Ödüllü reklam: günde en çok [rewardedDailyLimit] kez ----
  static const rewardedDailyLimit = 10;
  static const rewardedChips = 20;

  int get rewardedToday => _prefs.getString('p_rw_date') == _day(DateTime.now())
      ? (_prefs.getInt('p_rw_count') ?? 0)
      : 0;
  bool get rewardedLeft => rewardedToday < rewardedDailyLimit;
  Future<void> addRewardedWatch() async {
    final n = rewardedToday + 1;
    await _prefs.setString('p_rw_date', _day(DateTime.now()));
    await _prefs.setInt('p_rw_count', n);
  }

  /// Oynanacak seviye (1'den başlar, sınırsız).
  int get level => _prefs.getInt('p_level') ?? 1;
  Future<void> setLevel(int value) => _prefs.setInt('p_level', value);

  /// Oyun parası: çip. (Eski sürümdeki altınlar çipe aktarılır.)
  int get chips => _prefs.getInt('p_chips') ?? (_prefs.getInt('p_coins') ?? 200);
  Future<void> setChips(int value) => _prefs.setInt('p_chips', value);

  /// Başlangıç paketi alındı mı (alındıysa tam ekran reklam yok).
  bool get starterBought => _prefs.getBool('p_starter') ?? false;
  Future<void> setStarterBought() => _prefs.setBool('p_starter', true);

  /// Stoktaki jokerler (çarkıfelek ve paketlerden gelir).
  int jokers(String id) => _prefs.getInt('p_joker_$id') ?? 0;
  Future<void> addJoker(String id, int n) =>
      _prefs.setInt('p_joker_$id', (jokers(id) + n).clamp(0, 999).toInt());

  // ---- Günlük giriş bonusu ----
  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Bugün bonus alınabilir mi?
  bool get dailyAvailable => !clockMovedBack && _prefs.getString('p_daily_date') != _day(DateTime.now());

  /// Bugün alınırsa serinin kaçıncı günü olur (1–7 arası döner).
  int get nextDailyDay {
    final last = _prefs.getString('p_daily_date');
    final yesterday = _day(DateTime.now().subtract(const Duration(days: 1)));
    final streak = last == yesterday ? (_prefs.getInt('p_daily_streak') ?? 0) : 0;
    return streak % 7 + 1;
  }

  Future<void> claimDaily(int day) async {
    await _touchClock();
    await _prefs.setString('p_daily_date', _day(DateTime.now()));
    await _prefs.setInt('p_daily_streak', day);
  }

  /// Kazanılan enstrüman sayısı: tamamlanan her 30 bölümde bir.
  int get instrumentsUnlocked => (level - 1) ~/ 30;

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

  /// Oynanmakta olan seviyenin tahtası (uygulama kapanınca aynı tahta açılsın).
  Board? board(int level) {
    final raw = _prefs.getString('p_board');
    if (raw == null) return null;
    try {
      final b = Board.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      return b.level == level ? b : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> setBoard(Board b) => _prefs.setString('p_board', jsonEncode(b.toJson()));

  /// Son seviyelerde çıkan kelimeler (tekrar etmesin diye).
  List<String> get recentWords => _prefs.getStringList('p_recent') ?? const [];

  Future<void> addRecentWords(Iterable<String> words, {int keep = 700}) {
    final list = [...recentWords, ...words];
    final trimmed = list.length > keep ? list.sublist(list.length - keep) : list;
    return _prefs.setStringList('p_recent', trimmed);
  }

  Future<void> clearLevel(int level) async {
    await _prefs.remove('p_board');
    await _prefs.remove('p_found_$level');
    await _prefs.remove('p_hint_$level');
  }
}
