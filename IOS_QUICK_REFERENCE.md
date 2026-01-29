# iOS Build Quick Reference

## 🚀 Quick Start (macOS only)

### Development Build & Run
```bash
# Run on simulator
flutter run

# Run on specific device
flutter run -d ios

# List available iOS devices
flutter devices
```

### Release Build
```bash
# Build iOS app
flutter build ios --release

# Output akan di: build/ios/iphoneos/Runner.app
```

## 📋 Complete Build Process

### 1. Setup (First Time Only)
```bash
# Di macOS:
bash setup_ios.sh

# Atau manual:
flutter clean
flutter pub get
cd ios
pod install --repo-update
cd ..
```

### 2. Development Build
```bash
# Option 1: Flutter CLI
flutter run

# Option 2: Xcode
open ios/Runner.xcworkspace
# Di Xcode: Product > Run (⌘R)
```

### 3. Release Build
```bash
# Build release
flutter build ios --release

# Check output
ls -la build/ios/iphoneos/

# Create IPA
open ios/Runner.xcworkspace
# Product > Archive
```

## 🔐 Code Signing Setup

### For Development (Automatic)
```bash
# Xcode akan handle signing otomatis
flutter run
```

### For AppStore (Manual Setup Required)
```
1. Open ios/Runner.xcworkspace di Xcode
2. Select "Runner" project
3. Select "Runner" target
4. Tab "Signing & Capabilities"
5. Pilih Team (Apple Developer Account)
6. Pastikan Bundle ID: com.presensi.app
```

## 📦 Build Outputs

| Build Type | Location | Size |
|-----------|----------|------|
| Debug (Simulator) | `build/ios/Debug-iphonesimulator/` | ~200-300 MB |
| Release (Device) | `build/ios/iphoneos/` | ~40-60 MB |
| IPA (AppStore) | `build/ios/iphoneos/` | ~40-60 MB |

## ⚡ Tips & Tricks

### Faster Builds
```bash
# Skip unnecessary code signing
flutter run --no-codesign

# Use BuildCache
flutter run --release
```

### Debugging
```bash
# Verbose output
flutter run -v

# Specific logs
flutter logs -f
```

### Clean Build (If Issues)
```bash
flutter clean
cd ios
rm -rf Pods Podfile.lock
pod install --repo-update
cd ..
flutter pub get
flutter run
```

## 📱 Device Management

### List Devices
```bash
flutter devices
```

### Run on Specific Device
```bash
# Get device ID first
flutter devices

# Run on device
flutter run -d <device_id>
```

### Physical iPhone Setup
1. Connect iPhone via USB
2. Trust computer di iPhone
3. `flutter devices` harus menampilkan device
4. `flutter run` akan build & run

## 🐛 Common Issues & Solutions

### "Xcode not found"
```bash
xcode-select --install
# Or download from App Store
```

### "CocoaPods errors"
```bash
cd ios
rm -rf Pods
pod install --repo-update
cd ..
```

### "Pod install fails"
```bash
cd ios
pod repo update
pod install --repo-update
cd ..
```

### "Device not recognized"
```bash
killall -9 usbmuxd
# Disconnect & reconnect iPhone
flutter devices
```

### "Code signing error"
```bash
# Re-enable automatic signing
# Xcode > Runner > Signing & Capabilities
# ✓ Automatically manage signing
```

## 🔗 Useful Links

- [Flutter iOS Docs](https://flutter.dev/docs/deployment/ios)
- [Xcode Documentation](https://developer.apple.com/xcode/)
- [App Store Connect](https://appstoreconnect.apple.com/)
- [Apple Developer](https://developer.apple.com/)

## ✅ Pre-Build Checklist

- [ ] On macOS
- [ ] Xcode installed (`xcode-select -p`)
- [ ] Flutter installed (`flutter --version`)
- [ ] CocoaPods installed (`pod --version`)
- [ ] All dependencies downloaded (`flutter pub get`)
- [ ] iOS pods updated (`cd ios && pod install`)
- [ ] No Dart errors (`flutter analyze`)
- [ ] Tests passing (`flutter test`)

---

**Platform**: macOS only
**Minimum iOS**: 11.0
**Last Updated**: January 2026
