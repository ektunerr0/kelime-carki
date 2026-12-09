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

echo "2/4  Uygulama adı ayarlanıyor: $APP_NAME"
sed -i '' "s/android:label=\"[^\"]*\"/android:label=\"$APP_NAME\"/" android/app/src/main/AndroidManifest.xml
plutil -replace CFBundleDisplayName -string "$APP_NAME" ios/Runner/Info.plist
plutil -replace CFBundleName -string "$APP_NAME" ios/Runner/Info.plist
# iPad'de tam ekran + dikey (App Store kontrolü için gerekli)
plutil -replace UIRequiresFullScreen -bool YES ios/Runner/Info.plist
plutil -replace ITSAppUsesNonExemptEncryption -bool NO ios/Runner/Info.plist

echo "3/4  Paketler indiriliyor..."
flutter pub get

echo "4/4  Seviye testi çalışıyor..."
flutter test

echo ""
echo "✅ Hazır!"
echo "   Telefonda dene:      flutter run"
echo "   Android (Play):      flutter build appbundle"
echo "   iPhone (App Store):  open ios/Runner.xcworkspace   (Xcode'da Archive)"
