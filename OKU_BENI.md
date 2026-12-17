# Kelime Peteği – Türkçe Petek Bulmaca

Harfler bal peteği gibi iç içe altıgenlerde durur. Parmağını komşu petekler üzerinde **her yöne**
(sağa, sola, çapraz yukarı, çapraz aşağı) kaydırarak kelimeleri bulursun. Tahtadaki her harf bir kelimeye aittir.

- Kaydırırken petekler **sarı** yanar; kelime doğruysa **yeşil**, yanlışsa **kırmızı** olur ve titrer.
- Her seviye rastgele kelimelerle üretilir, seviye sınırı yoktur. Tahta seviye ilerledikçe büyür (12 → 36 petek).
- **Jokerler:** Harf (20 çip) – bir kelimenin sıradaki harfi · İlk Harfler (40) – bütün kelimelerin ilk harfi · Kelime (60) – bir kelimeyi bulur.
- Seviye başına +20 çip, ilerleme otomatik kaydedilir.

## APK (Android)
Her GitHub yüklemesinde APK otomatik derlenir: **Releases** sayfasından indir.

## Mac'te iPhone / iPad
1. Xcode'u kur, sonra Terminal: `brew install --cask flutter && brew install cocoapods`
2. Proje klasöründe: `bash kurulum.sh`
3. `open ios/Runner.xcworkspace` → Signing'de Apple hesabını seç → **Product › Archive** → App Store Connect'e yükle.

## Kelime eklemek
1400+ kelime üç seviyede: kolay (ilk 15 seviye), orta (50. seviyeye kadar), zor. Son ~100 seviyede çıkan kelimeler tekrar gelmez. Kelime eklemek için `tools/kelimeler.py` içine küçük harfle yaz, `python3 tools/kelimeler.py lib/words.dart` çalıştır.

## Dosyalar
- `lib/board.dart` – petek tahtası ve rastgele seviye üretici
- `lib/hex_board.dart` – altıgen çizimi, kaydırma, renkler ve animasyonlar
- `lib/game_screen.dart` – oyun ekranı, jokerler, seviye sonu
- `lib/words.dart` – kelime havuzu

## Mağaza ürünleri (Play Console ve App Store Connect'te aynı kimliklerle aç)
| Kimlik | Tür | İçerik |
|---|---|---|
| `petek_baslangic_paketi` | Tek seferlik (non-consumable) | 1000 çip + tam ekran reklamlar kalkar |
| `petek_cip_250` | Tüketilebilir | 250 çip |
| `petek_cip_1200` | Tüketilebilir | 1200 çip |
| `petek_cip_3000` | Tüketilebilir | 3000 çip |
| `petek_cip_7500` | Tüketilebilir | 7500 çip |

Paketler Harf Kaydır ile aynı. Kimliklerin başındaki `petek_`, aynı hesaptaki Harf Kaydır ürünleriyle çakışmasın diye var.
Harf Kaydır'ın fiyat planı: başlangıç 49,99 TL · 250 çip 29,99 · 1200 çip 79,99 · 3000 çip 149,99 · 7500 çip 299,99.
Fiyatları mağaza panelinde sen belirlersin, oyun mağazanın gösterdiği fiyatı yazar.

## Reklamlar (AdMob)
Şu an **Google test reklamları** gösteriliyor. Yayından önce:
- Banner, tam ekran ve ödüllü reklam kimliklerini `lib/ads.dart` içine,
- AdMob uygulama kimliklerini `tools/platform_ayarla.py` içine yaz.
Tam ekran reklam bölüm sonunda çıkar, iki reklam arasında en az 45 saniye olur. Başlangıç paketi alan görmez.

**Ödüllü reklam:** oyuncu isterse izler; +20 çip ya da bölüm ödülünün 2 katı. Günde en çok 10 kez.

## Tasarım (Harf Kaydır ile ortak)
Renkler, butonlar, pencereler `lib/theme.dart`; harf taşları `lib/tiles.dart`; sesler `assets/sounds` (`tools/ses_uret.py`).
Simge çizimi `assets/icon/icon_kaynak.svg` ("B" yazı tipi = Baloo 2 ExtraBold).
Ekran görüntüleri: `flutter test --update-goldens test_ekran` → `test_ekran/cikti/`.

## Enstrüman görselleri
20 fotoğraf Wikimedia Commons'tan, serbest lisanslı (CC BY / CC BY-SA / CC0 / kamu malı).
Fotoğraf sahipleri ve lisansları her enstrümanın detay sayfasında yazar (lisans gereği kalmalı).

## Kaçak kelime kontrolü
Tahtada sorulan kelimeler dışında 3+ harfli anlamlı bir Türkçe kelime yan yana gelmez.
Kontrol listesi `lib/dictionary.dart` (≈3.600 yaygın kelime + oyunun kelime havuzu),
`tools/sozluk_uret.py` ile Vikisözlük kelime listesi ve OpenSubtitles sıklık listesinden (ikisi de CC BY-SA) üretildi.
