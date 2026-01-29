# iOS Build Guide - Aplikasi Presensi

## 📋 Persyaratan Sistem

### Hardware
- Mac dengan Apple Silicon atau Intel processor
- Minimum 8GB RAM (recommended 16GB)
- Minimum 20GB free storage

### Software
- **Xcode**: 14.0 atau lebih baru (dari App Store)
- **CocoaPods**: Package manager untuk iOS dependencies
- **Flutter SDK**: Sudah terinstall (gunakan `flutter doctor`)
- **iOS SDK**: Minimum iOS 11.0

## 🔧 Setup Awal (Pertama Kali)

### 1. Verify Flutter & iOS Environment
```bash
flutter doctor
```

Pastikan output menunjukkan ✓ (checkmark) untuk:
- Flutter
- Android toolchain (Android SDK)
- Xcode
- CocoaPods
- Connected device atau iOS simulator

### 2. Install/Update Dependencies
```bash
# Clean semua build files
flutter clean

# Get dependencies
flutter pub get

# iOS-specific setup
cd ios
pod install --repo-update
cd ..
```

### 3. Configure iOS Project
```bash
# Generate runner app
flutter pub get

# Update iOS pods
cd ios
pod update
cd ..
```

## 🏗️ Build Variants

### A. Development Build (untuk testing)

#### Method 1: Using Flutter CLI (Recommended)
```bash
# Build & run di simulator
flutter run -d <device_id>

# Build only (tanpa run)
flutter build ios --debug --simulator
```

#### Method 2: Using Xcode
```bash
# Buka iOS project
open ios/Runner.xcworkspace

# Di Xcode:
# 1. Select target device (simulator atau physical device)
# 2. Product > Build (⌘B) atau Scheme Runner
# 3. Product > Run (⌘R)
```

### B. Release Build (untuk AppStore)

#### Step 1: Configure Signing & Capabilities
```bash
open ios/Runner.xcworkspace
```

Dalam Xcode:
1. Pilih "Runner" project di sidebar
2. Pilih "Runner" target
3. Tab "Signing & Capabilities"
4. Pastikan Apple ID terpilih dengan Team ID yang valid
5. Pastikan Bundle Identifier sesuai (com.presensi.app)

#### Step 2: Build Release
```bash
# Option A: Using Flutter
flutter build ios --release

# Option B: Using Xcode
# Di Xcode:
# 1. Select "Runner" scheme
# 2. Edit Scheme > Run > Build Configuration > Release
# 3. Product > Archive
```

### C. Development IPA (untuk internal testing)

```bash
# Build IPA development
flutter build ios --debug --codesign

# Atau manual di Xcode:
# Product > Build For > Running
# Kemudian export sebagai .ipa
```

## 📦 Cara Build & Output

### Build Command Lengkap
```bash
flutter build ios \
  --release \
  --verbose \
  --dart-define=FLAVOR=production
```

### Output Locations
- **Debug**: `build/ios/Debug-iphonesimulator/Runner.app`
- **Release**: `build/ios/iphoneos/Runner.app`
- **IPA**: `build/ios/iphoneos/Runner.ipa`
- **Xcode Build**: `build/ios/iphoneos/` (jika build dari Xcode)

### Install & Run

#### Ke Simulator
```bash
# Run development
flutter run

# Run release (manual)
open build/ios/Debug-iphonesimulator/Runner.app
```

#### Ke Physical Device
```bash
# Automatic
flutter run -d <device_udid>

# Manual dengan IPA
# 1. Connect iPhone ke Mac
# 2. Di Xcode: Window > Devices and Simulators
# 3. Pilih device, drag-drop .ipa ke dalamnya
# Atau: Xcode > Product > Destination > [Your Device]
```

## 🔐 Code Signing Configuration

### Untuk Testing (Development)
```bash
# Automatic signing (recommended)
# Di Xcode: Runner > Signing & Capabilities
# ✓ Automatically manage signing
# Team ID: Pilih Apple ID Anda
```

### Untuk Production (AppStore)

1. **Create Provisioning Profile** di Apple Developer Portal:
   - Buka [https://developer.apple.com](https://developer.apple.com)
   - Certificates, IDs & Profiles > Provisioning Profiles > +
   - Select App Store
   - Bundle ID: `com.presensi.app`
   - Select Certificate
   - Download & install

2. **Configure in Xcode**:
   ```
   Runner > Signing & Capabilities
   ✓ Automatically manage signing
   Team: [Pilih team Anda]
   ```

3. **Build & Archive**:
   ```bash
   flutter build ios --release
   ```

## 🚀 Publishing to App Store

### Prerequisites
- Apple Developer Account (99$/year)
- App ID & Bundle ID registered
- Code signing certificates

### Steps

1. **Prepare App Store Connect**
   ```
   https://appstoreconnect.apple.com/
   - Create new app
   - Fill metadata (description, screenshots, etc)
   ```

2. **Build & Archive**
   ```bash
   # Option A: Flutter
   flutter build ios --release
   cd ios
   xcodebuild -workspace Runner.xcworkspace \
     -scheme Runner \
     -configuration Release \
     -archivePath build/Runner.xcarchive \
     archive

   # Option B: Via Xcode GUI
   # Product > Archive
   ```

3. **Export Archive**
   ```
   Xcode: Window > Organizer
   - Select Archive
   - Distribute App
   - Select "App Store Connect"
   - Next > Upload
   ```

4. **Submit for Review**
   ```
   App Store Connect > TestFlight atau App Store
   - Fill in release notes
   - Select build
   - Submit for Review
   ```

## 🐛 Troubleshooting

### Pod Issues
```bash
# Clear pods
cd ios
rm -rf Pods
rm Podfile.lock
pod install --repo-update
cd ..
```

### Build Cache Issues
```bash
flutter clean
cd ios
rm -rf Pods Build
rm Podfile.lock
pod install --repo-update
cd ..
flutter pub get
flutter build ios --release
```

### Xcode Build Errors
```bash
# Run doctor untuk diagnosis
flutter doctor -v

# Clean derived data
rm -rf ~/Library/Developer/Xcode/DerivedData/*

# Rebuild
flutter clean
flutter pub get
flutter build ios --release
```

### Signing Issues
```bash
# Reset signing
# Di Xcode: Runner > Signing & Capabilities
# Unchecked "Automatically manage signing"
# Checked kembali, pilih team
# Clean & rebuild
```

### Device Not Detected
```bash
# Kill Xcode & reconnect
killall Xcode
# Disconnect & reconnect device

# Or update iOS
# Settings > General > Software Update on iPhone
```

## 📊 Build Optimization

### Reduce Build Size
```bash
# Strip symbols untuk production
flutter build ios --release --strip

# Enable tree-shaking
# Sudah default di Flutter release build
```

### Faster Development Builds
```bash
# Skip CocoaPods for faster builds
flutter run --no-codesign
```

## 🔄 CI/CD Integration

### GitHub Actions Example
```yaml
name: iOS Build

on: [push, pull_request]

jobs:
  build:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.x'
          
      - name: Get dependencies
        run: flutter pub get
        
      - name: Build iOS
        run: flutter build ios --release
        
      - name: Upload to TestFlight
        run: |
          # Configure fastlane or xcode-export
          # Upload IPA to TestFlight
```

## 📝 Important Notes

1. **Bundle ID**: `com.presensi.app` harus konsisten di:
   - pubspec.yaml
   - ios/Runner/Info.plist
   - Xcode project settings

2. **Minimum iOS Version**: 11.0 (di Runner/Info.plist)

3. **Signing Certificate**: 
   - Untuk development: automatic signing
   - Untuk production: Apple Developer Account required

4. **Firebase Setup**: Pastikan `GoogleService-Info.plist` sudah ditambahkan ke Xcode:
   ```
   1. Download dari Firebase Console
   2. Drag ke Xcode project
   3. Pastikan di Runner target
   ```

5. **Permissions**: Pastikan semua permissions di Info.plist:
   - Location Services (NSLocationWhenInUseUsageDescription)
   - Camera (NSCameraUsageDescription)
   - Photo Library (NSPhotoLibraryUsageDescription)

## ✅ Checklist Pre-Release

- [ ] flutter doctor menunjukkan semua ✓
- [ ] flutter test berjalan tanpa error
- [ ] flutter build ios --release berhasil
- [ ] Firebase configuration sudah valid
- [ ] Code signing certificate valid
- [ ] Semua permissions di Info.plist terkonfigurasi
- [ ] App version & build number updated
- [ ] Screenshots & metadata siap di App Store
- [ ] Privacy Policy & Terms & Conditions siap
- [ ] TestFlight build berhasil diunggah

## 📞 Resources

- Flutter iOS Docs: https://flutter.dev/docs/deployment/ios
- Xcode Docs: https://developer.apple.com/documentation/
- App Store Connect: https://appstoreconnect.apple.com/
- Firebase iOS Setup: https://firebase.google.com/docs/ios/setup

---

**Last Updated**: January 2026
**Flutter Version**: 3.x
**Target iOS Version**: 11.0+
