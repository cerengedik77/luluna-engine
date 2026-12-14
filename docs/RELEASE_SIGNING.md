# Android release imzalama (LuLuna)

Bu dosya yol haritası **Gün 6.1** içindir. Gerçek şifre / `.jks` asla commit edilmez
(`android/.gitignore` zaten `key.properties` ve `*.jks` yok sayar).

## 1. Keystore oluştur (bir kez)

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias luluna
```

Dosyayı `android/` altına koy (veya `key.properties` içinde göreli yol ver).

## 2. key.properties

```bash
cp android/key.properties.example android/key.properties
```

Değerleri doldur. `storeFile` yolu `android/app` göreli veya proje köküne göre `android/key.properties` içinden `file(...)` ile çözülür — şablonda `../upload-keystore.jks` = `android/upload-keystore.jks`.

## 3. Release derle

```bash
flutter build apk --release
# veya
flutter build appbundle --release
```

`key.properties` yoksa Gradle **debug** imzasına düşer (yerel test için).

## iOS (Gün 6.2)

- Bundle ID: `com.luluna.app`
- Display name: `Luluna`
- Sürüm: `pubspec.yaml` → `FLUTTER_BUILD_NAME` / `FLUTTER_BUILD_NUMBER`
- Xcode’da Signing & Capabilities → Team + Distribution sertifikası
