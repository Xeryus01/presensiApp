# iOS Build Commands Reference

## 🎯 Standard Build Commands

### Development Build

#### Debug on Simulator
```bash
flutter run
```

#### Debug on Specific Simulator
```bash
# List available simulators
flutter devices

# Run on specific simulator
flutter run -d <simulator_id>
```

#### Debug on Physical Device
```bash
# Connect iPhone via USB & trust computer
flutter devices

# Run on physical device
flutter run -d <device_id>
```

### Release Build

#### Full Release Build
```bash
flutter build ios --release
```

#### Verbose Build (for debugging)
```bash
flutter build ios --release --verbose
```

#### Build with Dart Defines
```bash
flutter build ios --release \
  --dart-define=FLAVOR=production
```

## 🏗️ Advanced Build Commands

### Build for Specific Platform

#### iPhone Only
```bash
flutter build ios --release --target-platform=ios
```

#### Build with Custom Output
```bash
flutter build ios --release \
  -o custom_build_output
```

### Minimal Build

#### Skip Code Signing
```bash
flutter run --no-codesign
```

#### Build without Strip
```bash
flutter build ios --release --no-strip
```

## 📦 IPA Generation

### Create IPA via Flutter
```bash
# Build IPA
flutter build ios --release

# IPA location: build/ios/iphoneos/Runner.ipa
```

### Create IPA via Xcode
```bash
# Open workspace
open ios/Runner.xcworkspace

# In Xcode:
# 1. Select Runner scheme
# 2. Product > Archive
# 3. Window > Organizer
# 4. Select Archive > Distribute App
# 5. Choose "App Store Connect"
# 6. Follow steps to export IPA
```

### Export IPA Manually
```bash
# Archive first
xcodebuild -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Release \
  -archivePath build/Runner.xcarchive \
  archive

# Export IPA
xcodebuild -exportArchive \
  -archivePath build/Runner.xcarchive \
  -exportPath build/ios/iphoneos \
  -exportOptionsPlist ios/ExportOptions.plist
```

## 🧹 Cleaning & Maintenance

### Basic Clean
```bash
flutter clean
```

### Deep Clean
```bash
# Remove everything and reinstall
flutter clean
cd ios
rm -rf Pods Podfile.lock build
pod install --repo-update
cd ..
flutter pub get
```

### Cache Clear
```bash
# Clear Dart cache
rm -rf ~/.dart/cache

# Clear pub cache
rm -rf ~/.pub-cache

# Clear Xcode cache
rm -rf ~/Library/Developer/Xcode/DerivedData/*
```

## 📊 Build Information

### Show Build Info
```bash
# Show Flutter version
flutter --version

# Show Flutter environment
flutter --version --verbose

# Show iOS SDK version
xcode-select -p
# Output: /Applications/Xcode.app/Contents/Developer

# Show CocoaPods version
pod --version
```

### Check Device/Simulator

#### List All Devices
```bash
flutter devices
```

#### List iOS Simulators
```bash
xcrun xctrace list devices
# or
open /Applications/Xcode.app/Contents/Developer/Applications/Simulator.app
```

#### Check Device Status
```bash
# Show connected devices
xcrun xctrace list devices
```

## 🔐 Code Signing Commands

### Check Signing Identities
```bash
# List all signing identities
security find-identity -v -p codesigning

# Or via Xcode
# Preferences > Accounts > Manage Certificates
```

### Automatic Signing
```bash
# Let Xcode handle signing (recommended)
flutter run
```

### Manual Signing Setup
```bash
# Open in Xcode to configure
open ios/Runner.xcworkspace
# Select Runner > Signing & Capabilities
# Configure team and signing certificate
```

## 🚀 Deployment Commands

### Build & Deploy to TestFlight
```bash
# 1. Build
flutter build ios --release

# 2. Upload to TestFlight
# In Xcode:
open ios/Runner.xcworkspace
# Product > Archive > Distribute > App Store Connect
```

### Build & Deploy to App Store
```bash
# 1. Build
flutter build ios --release

# 2. Archive & Upload
# In Xcode:
open ios/Runner.xcworkspace
# Product > Archive > Distribute > App Store Connect > Upload
```

## 🔍 Debug Commands

### View Build Log
```bash
# Verbose build log
flutter build ios --release --verbose 2>&1 | tee build.log

# Check log file
cat build.log
```

### View Device Logs
```bash
# Real-time logs
flutter logs -f

# Filter by app
flutter logs -f | grep presensi
```

### Xcode Build Details
```bash
# Show build output
flutter build ios --verbose

# Show architecture details
xcodebuild -showsdks
```

## 📈 Optimization Commands

### Build Size Analysis
```bash
# After build, check size
ls -lh build/ios/iphoneos/

# Or check binary
du -sh build/ios/iphoneos/Runner.app/Runner
```

### Profile Build
```bash
# Measure build time
time flutter build ios --release

# Detailed timing
flutter build ios --release --verbose 2>&1 | grep "completed"
```

## 🔄 Continuous Integration

### GitHub Actions Build
```bash
# Example: .github/workflows/ios-build.yml
name: iOS Build
on: [push]

jobs:
  build:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.x'
      - run: flutter pub get
      - run: flutter build ios --release
```

## 📋 Complete Build Workflow

### From Start to Finish

```bash
# 1. Setup (first time only)
bash setup_ios.sh

# 2. Get latest code
git pull

# 3. Get dependencies
flutter pub get

# 4. Test
flutter test

# 5. Analyze code
flutter analyze

# 6. Build debug
flutter run

# 7. Build release
flutter build ios --release

# 8. Check output
ls -la build/ios/iphoneos/

# 9. Create IPA (in Xcode)
open ios/Runner.xcworkspace
# Product > Archive > Distribute > Export as IPA

# 10. Deploy to TestFlight
# Upload IPA from Xcode Organizer
```

## 🎯 Useful Aliases

Add to `.zshrc` or `.bashrc`:

```bash
# iOS build commands
alias fbuild="flutter build ios --release"
alias frun="flutter run"
alias fclean="flutter clean && cd ios && rm -rf Pods Podfile.lock && pod install --repo-update && cd .."
alias fiosx="open ios/Runner.xcworkspace"
alias fiospod="cd ios && pod install --repo-update && cd .."

# Usage:
# fbuild            - Build release
# frun              - Run on simulator
# fclean            - Full clean & setup
# fiosx             - Open in Xcode
# fiospod           - Update pods
```

## 🆘 Emergency Commands

### Force Rebuild Everything
```bash
flutter clean
cd ios
rm -rf Pods Podfile.lock .symlinks Flutter/Flutter.framework
pod install --repo-update
cd ..
flutter pub get
flutter build ios --release --verbose
```

### Reset Xcode Cache
```bash
rm -rf ~/Library/Developer/Xcode/DerivedData/*
rm -rf ~/.cocoapods/repos/*
pod repo update
cd ios
pod install --repo-update
cd ..
```

### Reset Flutter Environment
```bash
flutter clean
flutter pub get
rm -rf ios/Pods ios/Podfile.lock
flutter pub get
cd ios && pod install --repo-update && cd ..
```

---

## Command Cheat Sheet

| Task | Command |
|------|---------|
| Run Debug | `flutter run` |
| Build Release | `flutter build ios --release` |
| Open in Xcode | `open ios/Runner.xcworkspace` |
| Update Pods | `cd ios && pod install --repo-update && cd ..` |
| Full Clean | `flutter clean && cd ios && rm -rf Pods && pod install && cd ..` |
| View Logs | `flutter logs -f` |
| List Devices | `flutter devices` |
| Check Setup | `flutter doctor -v` |
| Analyze | `flutter analyze` |
| Format Code | `flutter format lib/` |

---

**Last Updated**: January 2026
**Flutter Version**: 3.x
**Target iOS**: 13.0+
