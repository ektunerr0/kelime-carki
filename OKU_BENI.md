# Kelime Çarkı – Türkçe Kelime Bulmaca

Harf çarkında parmağını harflerin üzerinde gezdirip kelime kurarsın, bulduğun kelimeler çengel bulmaca ızgarasına yerleşir.
Tek kod Android, iPhone ve iPad'de çalışır (Flutter).

**Özellikler:** 30 seviye (3 harften 8 harfe), karıştır düğmesi, altınla ipucu (25 altın = 1 harf), seviye başına +15 altın,
ilerleme kaydı (uygulama kapansa da kaldığın yerden devam), seviye seçme ekranı, titreşim geri bildirimi.

---

## 1) Mac'te ilk kurulum (bir kere yapılır)

1. **Xcode**'u App Store'dan kur, bir kere aç, lisansı kabul et.
2. Terminal'i aç ve sırayla:
   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"   # Homebrew yoksa
   brew install --cask flutter
   brew install cocoapods
   flutter doctor
   ```
   `flutter doctor` eksik bir şey söylerse (ör. Android Studio) onu kur.

## 2) Projeyi hazırla

Zip'i aç, Terminal'de klasöre gir:
```bash
cd ~/Downloads/kelime_bulmaca
bash kurulum.sh
```
Bu betik Android ve iOS klasörlerini oluşturur, uygulama adını **Kelime Çarkı** yapar ve seviyeleri test eder.

> Paket kimliği `com.eckaplan.kelime_bulmaca`. Değiştirmek istersen `kurulum.sh` içindeki `ORG=` satırını **çalıştırmadan önce** değiştir.
> Mağazaya yükledikten sonra değiştirilemez.

## 3) Telefonda dene
Telefonu kabloyla bağla (iPhone'da *Geliştirici Modu* açık olmalı):
```bash
flutter run
```

## 4) iPhone / iPad – App Store
1. `open ios/Runner.xcworkspace`
2. Xcode'da sol üstte **Runner** → *Signing & Capabilities* → **Team** kısmından Apple Developer hesabını seç.
3. Üstte cihaz olarak **Any iOS Device** seç → menüden **Product › Archive**.
4. Açılan pencerede **Distribute App › App Store Connect** → yükle.
5. appstoreconnect.apple.com'da uygulamayı oluştur, ekran görüntülerini ekle, incelemeye gönder.

## 5) Android – Google Play
```bash
flutter build appbundle
```
Çıkan dosya: `build/app/outputs/bundle/release/app-release.aab` → Play Console'a yüklenir.
(Yüklemeden önce imza anahtarı ayarlanmalı – istersen adım adım birlikte yaparız.)

---

## Yeni seviye eklemek
`assets/levels.json` dosyasını Claude ile birlikte üretiyoruz (harfler + kelimeler + ızgara yerleşimi).
Yeni seviye istediğinde harfleri/kelimeleri söylemen yeterli.

## Dosyalar
- `lib/game_screen.dart` – oyun ekranı (ipucu, karıştır, seviye bitişi)
- `lib/widgets/letter_wheel.dart` – harf çarkı
- `lib/widgets/crossword_grid.dart` – bulmaca ızgarası
- `lib/home_screen.dart` – ana menü ve seviye seçimi
- `assets/levels.json` – 30 seviye
