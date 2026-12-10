# Kelime Peteği – Türkçe Petek Bulmaca

Harfler bal peteği gibi iç içe altıgenlerde durur. Parmağını komşu petekler üzerinde **her yöne**
(sağa, sola, çapraz yukarı, çapraz aşağı) kaydırarak kelimeleri bulursun. Tahtadaki her harf bir kelimeye aittir.

- Kaydırırken petekler **sarı** yanar; kelime doğruysa **yeşil**, yanlışsa **kırmızı** olur ve titrer.
- Her seviye rastgele kelimelerle üretilir, seviye sınırı yoktur. Tahta seviye ilerledikçe büyür (12 → 36 petek).
- **Jokerler:** Harf (20 altın) – bir kelimenin sıradaki harfi · İlk Harfler (40) – bütün kelimelerin ilk harfi · Kelime (60) – bir kelimeyi bulur.
- Seviye başına +20 altın, ilerleme otomatik kaydedilir.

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
| `baslangic_paketi` | Tek seferlik (non-consumable) | 1500 çip + tam ekran reklamlar kalkar |
| `cip_250` | Tüketilebilir | 250 çip |
| `cip_700` | Tüketilebilir | 700 çip |
| `cip_1500` | Tüketilebilir | 1500 çip |
| `cip_4000` | Tüketilebilir | 4000 çip |

Fiyatları mağaza panelinde sen belirlersin, oyun mağazanın gösterdiği fiyatı yazar.

## Reklamlar (AdMob)
Şu an **Google test reklamları** gösteriliyor. Yayından önce:
- Banner ve tam ekran reklam kimliklerini `lib/ads.dart` içine,
- AdMob uygulama kimliklerini `tools/platform_ayarla.py` içine yaz.
Tam ekran reklam bölüm sonunda çıkar, iki reklam arasında en az 45 saniye olur. Başlangıç paketi alan görmez.

## Enstrüman görselleri
20 fotoğraf Wikimedia Commons'tan, serbest lisanslı (CC BY / CC BY-SA / CC0 / kamu malı).
Fotoğraf sahipleri ve lisansları her enstrümanın detay sayfasında yazar (lisans gereği kalmalı).

## Kaçak kelime kontrolü
Tahtada sorulan kelimeler dışında 3+ harfli anlamlı bir Türkçe kelime yan yana gelmez.
Kontrol listesi `lib/dictionary.dart` (≈3.600 yaygın kelime + oyunun kelime havuzu),
`tools/sozluk_uret.py` ile Vikisözlük kelime listesi ve OpenSubtitles sıklık listesinden (ikisi de CC BY-SA) üretildi.
