// Ekran görüntüsü üretir:  flutter test --update-goldens test_ekran
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:kelime_bulmaca/ads.dart';
import 'package:kelime_bulmaca/app.dart';
import 'package:kelime_bulmaca/board.dart';
import 'package:kelime_bulmaca/collection_screen.dart';
import 'package:kelime_bulmaca/game_screen.dart';
import 'package:kelime_bulmaca/hex_board.dart';
import 'package:kelime_bulmaca/home_screen.dart';
import 'package:kelime_bulmaca/instruments.dart';
import 'package:kelime_bulmaca/map_screen.dart';
import 'package:kelime_bulmaca/shop_screen.dart';
import 'package:kelime_bulmaca/storage.dart';
import 'package:kelime_bulmaca/store.dart';
import 'package:kelime_bulmaca/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await l.load();
}

String _today() {
  final d = DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

const _telefon = Size(390, 844);
const _kucuk = Size(375, 667);
const _tablet = Size(820, 1180);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _font(kFont, [for (final w in ['Medium', 'Bold', 'ExtraBold']) 'assets/fonts/Baloo2-$w.ttf']);
    await _font('MaterialIcons', [
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
    ]);
    SharedPreferences.setMockInitialValues({'p_level': 48, 'p_chips': 640, 'p_daily_date': _today()});
    appStorage = await GameStorage.load();
    appStore = StoreService(appStorage)..loading = false;
    const tl = {
      ProductIds.starter: '₺49,99',
      ProductIds.chips250: '₺29,99',
      ProductIds.chips1200: '₺79,99',
      ProductIds.chips3000: '₺149,99',
      ProductIds.chips7500: '₺299,99',
    };
    appStore.available = true;
    appStore.products = {
      for (final e in tl.entries)
        e.key: ProductDetails(
            id: e.key, title: '', description: '', price: e.value, rawPrice: 0, currencyCode: 'TRY')
    };
  });

  Future<void> open(WidgetTester t, Widget w, Size size) async {
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: kFont,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.gold, brightness: Brightness.dark),
      ),
      home: w,
    ));
    await t.runAsync(() async {
      final ctx = t.element(find.byType(Scaffold).first);
      for (final i in instruments.take(8)) {
        await precacheImage(AssetImage(i.asset), ctx);
      }
    });
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
  }

  Future<void> shot(WidgetTester t, String name) =>
      expectLater(find.byType(MaterialApp), matchesGoldenFile('cikti/$name.png'));

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  }

  for (final (ad, boy) in [('telefon', _telefon), ('kucuk', _kucuk), ('tablet', _tablet)]) {
    testWidgets('ana ekran $ad', (t) async {
      await open(t, const HomeScreen(), boy);
      await shot(t, 'ana_$ad');
      await close(t);
    });

    testWidgets('oyun $ad', (t) async {
      final b = Board.generate(48, seed: 5);
      await appStorage.setLevel(48);
      await appStorage.setBoard(b);
      await appStorage.setFound(48, {0, 1});
      await appStorage.setHints(48, {2: 1, 3: 2});
      await open(t, const GameScreen(), boy);
      // Bir kelimenin harflerini gerçekten kaydır: seçim ve doğru kelime akışı
      final rect = t.getRect(find.byType(HexBoard));
      Offset at(int i) {
        const q = 1.7320508075688772;
        final byW = rect.width / (q * (b.cols + 0.5)), byH = rect.height / (2 + 1.5 * (b.rows - 1));
        final r = [byW, byH, 58.0].reduce((x, y) => x < y ? x : y);
        final ox = (rect.width - q * r * (b.cols + 0.5)) / 2;
        final oy = (rect.height - r * (2 + 1.5 * (b.rows - 1))) / 2;
        final row = i ~/ b.cols;
        return rect.topLeft +
            Offset(ox + q * r * (i % b.cols + 0.5 + (row.isOdd ? 0.5 : 0)), oy + r + row * 1.5 * r);
      }

      final path = b.words[2].path;
      final g = await t.startGesture(at(path.first));
      for (final i in path.skip(1)) {
        await g.moveTo(at(i));
        await t.pump(const Duration(milliseconds: 60));
      }
      await t.pump(const Duration(milliseconds: 300));
      await shot(t, 'oyun_$ad');
      await g.up();
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 600));
      expect(appStorage.found(48), containsAll({0, 1, 2}));
      await close(t);
    });
  }

  testWidgets('en kalabalık tahta küçük telefona sığar', (t) async {
    var big = Board.generate(200, seed: 1);
    for (var s = 2; s < 12; s++) {
      final b = Board.generate(200, seed: s);
      if (b.cellCount > big.cellCount) big = b;
    }
    await appStorage.setLevel(200);
    await appStorage.setBoard(big);
    await appStorage.setFound(200, {});
    await open(t, const GameScreen(), _kucuk);
    await shot(t, 'oyun_kalabalik_kucuk');
    await close(t);
    await appStorage.setLevel(48);
  });

  testWidgets('mağaza', (t) async {
    Ads.instance.rewardedReady.value = true;
    await open(t, const ShopScreen(), _telefon);
    await shot(t, 'magaza');
    await close(t);
  });

  testWidgets('harita ve koleksiyon', (t) async {
    await open(t, MapScreen(storage: appStorage, onPlay: () {}), _telefon);
    await shot(t, 'harita');
    await open(t, CollectionScreen(storage: appStorage), _telefon);
    await shot(t, 'koleksiyon');
    await close(t);
  });

  for (final (ad, w) in [
    ('bolum_sonu', const WinDialog(level: 48, reward: 20)),
    ('durak_sonu', const WinDialog(level: 60, reward: 220, stage: 2)),
  ]) {
    testWidgets(ad, (t) async {
      Ads.instance.rewardedReady.value = true;
      await open(t, Scaffold(body: GradientBackground(child: w)), _kucuk);
      await t.pump(const Duration(milliseconds: 700));
      await shot(t, ad);
      await close(t);
    });
  }

  testWidgets('günlük bonus ve çark', (t) async {
    final p = await SharedPreferences.getInstance();
    await p.remove('p_daily_date');
    await open(t, const HomeScreen(), _telefon);
    await shot(t, 'gunluk');
    await t.tap(find.text('Ödülü Al'));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 500));
    await shot(t, 'cark');
    await close(t);
  });

  testWidgets('ayarlar', (t) async {
    await open(t, const HomeScreen(), _telefon);
    await t.tap(find.byIcon(Icons.settings_rounded));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await shot(t, 'ayarlar');
    await close(t);
  });
}
