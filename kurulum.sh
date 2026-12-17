#!/bin/bash
# Kelime Peteği - Android + iPhone/iPad proje kurulumu (Mac'te çalıştır)
# Kullanım:  cd kelime_bulmaca   &&   bash kurulum.sh
set -e

APP_NAME="Kelime Peteği"
ORG="com.eckaplan"   # Paket kimliği: com.eckaplan.kelime_bulmaca  (mağazaya yükledikten sonra değişmez!)

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter bulunamadı. Önce kur:  brew install --cask flutter"
  exit 1
fi

echo "1/4  Android ve iOS klasörleri oluşturuluyor..."
flutter create --platforms=android,ios --org "$ORG" --project-name kelime_bulmaca .

echo "2/4  Uygulama adı, AdMob ve sürüm ayarları yapılıyor..."
python3 tools/platform_ayarla.py

echo "3/4  Paketler indiriliyor, simge ve açılış ekranı hazırlanıyor..."
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create

echo "4/4  Seviye testi çalışıyor..."
flutter test

echo ""
echo "✅ Hazır!"
echo "   Telefonda dene:      flutter run"
echo "   Android (Play):      flutter build appbundle"
echo "   iPhone (App Store):  open ios/Runner.xcworkspace   (Xcode'da Archive)"
