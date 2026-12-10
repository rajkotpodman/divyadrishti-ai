# Google Play Store Release Guide — Vedic Kundali

Your Android project is configured for Google Play Store distribution (`applicationId`: `com.vedickundali.vedic_kundali`, R8 minification & resource shrinking enabled, offline Privacy Policy & Disclaimer screen included).

## 1. Generate a Release Upload Keystore

Run this once in PowerShell (using your installed JDK `keytool`):

```powershell
keytool -genkey -v -keystore android/app/upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

## 2. Configure Signing (`android/key.properties`)

1. Copy `android/key.properties.example` to `android/key.properties`.
2. Fill in your `storePassword`, `keyPassword`, `keyAlias=upload`, and `storeFile=../app/upload-keystore.jks`.
3. **Never commit `android/key.properties` or `upload-keystore.jks` to version control.**

## 3. Build for Google Play Store (`.aab`) or Direct Install (`.apk`)

- **Google Play Console (recommended App Bundle `.aab`)**:
  ```powershell
  flutter build appbundle --release
  ```
  Output: `build/app/outputs/bundle/release/app-release.aab`

- **Direct Android APK (`.apk`)**:
  ```powershell
  flutter build apk --release
  ```
  Output: `build/app/outputs/flutter-apk/app-release.apk`

- **Smaller per-ABI APKs**:
  ```powershell
  flutter build apk --release --split-per-abi
  ```

## 4. Play Console Checklist

- **App Name**: `Vedic Kundali - Jyotish`
- **Category**: Lifestyle / Books & Reference
- **Privacy Policy**: In-app offline Privacy Policy is included under the **About** tab (100% offline calculations, no personal data collected or transmitted).
- **Content Rating & Target Audience**: General audience; includes traditional astrology disclaimer.
