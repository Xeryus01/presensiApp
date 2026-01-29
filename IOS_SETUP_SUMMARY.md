# 📱 iOS Setup Summary - Presensi App

## 📌 Overview
Aplikasi Presensi sudah dikonfigurasi untuk mendukung iOS. Dokumentasi lengkap untuk setup, build, dan deployment iOS telah disediakan.

## 📂 Dokumentasi yang Tersedia

### 1. **IOS_BUILD_GUIDE.md** ⭐ START HERE
   - Panduan lengkap setup pertama kali
   - Instruksi build development
   - Instruksi build release & production
   - Troubleshooting lengkap
   - Checklist pre-release

### 2. **IOS_QUICK_REFERENCE.md** 🚀 QUICK START
   - Perintah-perintah umum
   - Quick build commands
   - Useful tips & tricks
   - Common issues & solutions

### 3. **IOS_PROJECT_CONFIG.md** ⚙️ TECHNICAL DETAILS
   - Project structure detail
   - Configuration files explanation
   - Build settings
   - Permissions setup
   - Performance optimization

## ⚡ Quick Start (5 Minutes)

### Requirement: macOS dengan Xcode

```bash
# 1. Setup (first time only)
bash setup_ios.sh

# 2. Run on simulator
flutter run

# 3. Run on physical device
flutter run -d ios

# 4. Build release
flutter build ios --release
```

## 🔧 Setup Checklist

### Sistem Requirement
- [ ] macOS 12.0+
- [ ] Xcode 14.0+ (dari App Store)
- [ ] Flutter 3.x
- [ ] CocoaPods

### Verification Commands
```bash
# Check Xcode
xcode-select -p

# Check Flutter
flutter doctor

# Check CocoaPods
pod --version
```

## 📦 Project Configuration

### App Details
- **App Name**: Presensi
- **Bundle ID**: com.presensi.app
- **Min iOS Version**: 11.0
- **Target iOS**: 13.0+
- **Orientations**: Portrait & Landscape

### Installed Plugins
```
✓ firebase_core
✓ firebase_auth
✓ cloud_firestore
✓ google_sign_in
✓ geolocator
✓ detect_fake_location
✓ flutter_map
✓ google_fonts
```

## 🚀 Build Commands

### Development
```bash
# Run on simulator
flutter run

# Run on device
flutter run -d ios

# Debug build
flutter build ios --debug
```

### Release (for App Store)
```bash
# Build release
flutter build ios --release

# Create archive
open ios/Runner.xcworkspace
# Product > Archive
```

## 📁 iOS Folder Structure

```
ios/
├── Runner/                     # Main app
│   ├── AppDelegate.swift      # Entry point
│   ├── Info.plist            # Configuration ✏️ EDITED
│   ├── Assets.xcassets/       # Icons & images
│   └── Base.lproj/            # UI screens
├── Runner.xcodeproj/          # Xcode project
├── Runner.xcworkspace/        # Workspace
├── Podfile                     # Dependencies ✏️ CREATED
└── Flutter/                    # Flutter framework
```

## 🔐 Code Signing Setup

### For Development (Easy)
```bash
# Automatic signing
flutter run
# Xcode handles everything
```

### For App Store (Manual)
```
1. Open: ios/Runner.xcworkspace
2. Select: Runner project
3. Tab: Signing & Capabilities
4. Select: Apple Developer Team
5. Build for: Archive
```

## 🛠️ Common Commands

```bash
# Clean everything
flutter clean

# Get dependencies
flutter pub get

# Update pods
cd ios && pod install --repo-update && cd ..

# Run tests
flutter test

# Analyze code
flutter analyze

# Check devices
flutter devices

# View logs
flutter logs -f

# Rebuild (full clean)
flutter clean && flutter pub get && cd ios && pod install --repo-update && cd ..
```

## 📝 Files Created/Modified

### New Files Created ✅
- [ ] `Podfile` - CocoaPods configuration
- [x] `setup_ios.sh` - Setup script (run on macOS)
- [x] `setup_ios.bat` - Windows helper script
- [x] `IOS_BUILD_GUIDE.md` - Complete guide
- [x] `IOS_QUICK_REFERENCE.md` - Quick reference
- [x] `IOS_PROJECT_CONFIG.md` - Technical details
- [x] `IOS_SETUP_SUMMARY.md` - This file

### Modified Files ✅
- [x] `ios/Runner/Info.plist` - Added permissions

## ⚠️ Important Notes

### Windows Users
- iOS build hanya bisa di macOS
- Gunakan Mac untuk development iOS
- Atau gunakan CI/CD (GitHub Actions) untuk automatic build

### Firebase Setup
```
⚠️ Pastikan GoogleService-Info.plist sudah:
1. Downloaded dari Firebase Console
2. Added ke Xcode project
3. Checked "Copy items if needed"
4. Added ke "Runner" target
```

### Permissions Required
Location, Camera, Photo Library sudah dikonfigurasi di `ios/Runner/Info.plist`

## 🔍 Verification Steps

```bash
# 1. Check flutter setup
flutter doctor -v

# 2. Check iOS environment
cd ios && pod install --repo-update && cd ..

# 3. Build debug app
flutter build ios --debug --simulator

# 4. Build release app
flutter build ios --release
```

## 📚 Documentation Map

```
START HERE
    ↓
IOS_BUILD_GUIDE.md (Complete setup)
    ↓
    ├─→ Development Build → IOS_QUICK_REFERENCE.md
    ├─→ Release Build → IOS_BUILD_GUIDE.md (Publishing section)
    ├─→ Issues → IOS_BUILD_GUIDE.md (Troubleshooting)
    └─→ Config Details → IOS_PROJECT_CONFIG.md
```

## 🎯 Next Steps

### 1. First Time Setup
```bash
# Jalankan di macOS
bash setup_ios.sh
```

### 2. Test Development Build
```bash
flutter run
```

### 3. Prepare for Release
- Update app version di `pubspec.yaml`
- Test semua features
- Create App Store Connect account
- Submit untuk review

### 4. Launch to App Store
Refer ke: **IOS_BUILD_GUIDE.md** → **Publishing to App Store** section

## 🐛 Troubleshooting Quick Links

| Issue | Solution |
|-------|----------|
| Xcode not found | Run: `xcode-select --install` |
| Pod errors | Run: `cd ios && pod install --repo-update` |
| Device not detected | `killall -9 usbmuxd` then reconnect |
| Build cache issues | `flutter clean` + `cd ios && rm -rf Pods` |
| Signing errors | Check: `ios/Runner/Signing & Capabilities` |

## 📞 Resources

- [Flutter iOS Docs](https://flutter.dev/docs/deployment/ios)
- [Xcode Documentation](https://developer.apple.com/documentation/xcode/)
- [App Store Connect](https://appstoreconnect.apple.com/)
- [Firebase Setup](https://firebase.google.com/docs/ios/setup)

## ✅ Success Checklist

- [ ] macOS dengan Xcode terinstall
- [ ] Flutter terinstall & working (`flutter doctor`)
- [ ] Baca `IOS_BUILD_GUIDE.md`
- [ ] Jalankan `bash setup_ios.sh`
- [ ] `flutter run` successful
- [ ] Built release app dengan `flutter build ios --release`
- [ ] Siap untuk production deployment

## 📊 Version Info

| Component | Version |
|-----------|---------|
| Flutter | 3.x |
| iOS Target | 13.0+ |
| iOS Minimum | 11.0 |
| Xcode | 14.0+ |
| CocoaPods | 1.11+ |

---

**Created**: January 2026
**Last Updated**: January 2026
**Status**: ✅ Complete & Ready to Build

### Need Help?
1. Check: `IOS_QUICK_REFERENCE.md` (common issues)
2. Read: `IOS_BUILD_GUIDE.md` (detailed guide)
3. Review: `IOS_PROJECT_CONFIG.md` (technical details)
