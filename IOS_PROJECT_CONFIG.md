# iOS Project Configuration - Presensi

## 📱 App Information

| Property | Value |
|----------|-------|
| App Name | Presensi |
| Bundle ID | com.presensi.app |
| Minimum iOS | 11.0 |
| Target iOS | 13.0+ (recommended) |
| Supported Devices | iPhone & iPad |
| Orientations | Portrait, Landscape |

## 🏗️ Project Structure

```
ios/
├── Runner/                          # Main app target
│   ├── AppDelegate.swift           # App entry point
│   ├── Info.plist                  # App configuration
│   ├── Assets.xcassets/            # App icons, images
│   ├── Base.lproj/                 # Storyboards
│   │   ├── Main.storyboard         # Main UI
│   │   └── LaunchScreen.storyboard # Launch screen
│   └── GeneratedPluginRegistrant   # Flutter plugins
├── Runner.xcodeproj/               # Xcode project
│   └── project.pbxproj             # Project configuration
├── Runner.xcworkspace/             # Xcode workspace
│   └── contents.xcworkspace        # Workspace configuration
├── Podfile                         # CocoaPods dependencies
└── Flutter/
    ├── Flutter.podspec             # Flutter framework
    ├── Release.xcconfig            # Release configuration
    └── Debug.xcconfig              # Debug configuration
```

## 🔧 Build Configuration Files

### 1. **ios/Podfile** (CocoaPods Dependencies)
- Manages iOS native dependencies
- Minimum iOS platform: 11.0
- Using `use_frameworks!` for modular headers

### 2. **ios/Runner/Info.plist** (App Configuration)
Contains:
- Bundle identifier
- App version
- Supported orientations
- Permissions (location, camera, photo library)
- Launch configuration

### 3. **ios/Runner.xcodeproj/project.pbxproj**
- Xcode project configuration
- Build settings for Debug/Release
- Signing configuration
- Target settings

### 4. **ios/Flutter/Release.xcconfig**
- Release build settings
- Optimization flags
- Strip symbols

### 5. **ios/Flutter/Debug.xcconfig**
- Debug build settings
- Debug symbols
- Development-specific flags

## 📦 Dependencies & Plugins

### Core Flutter Dependencies
- `firebase_core` - Firebase initialization
- `firebase_auth` - Authentication
- `cloud_firestore` - Database
- `google_sign_in` - Google authentication

### iOS-Specific Packages
- `geolocator` - Location services
- `detect_fake_location` - Fake location detection
- `flutter_map` - Map functionality
- `google_fonts` - Custom fonts

### CocoaPods Dependencies
Auto-installed via `pod install`:
- Firebase SDK
- Google Sign-In SDK
- Geolocator native libraries
- Flutter engine

## 🔐 Signing Configuration

### Development (Automatic)
```
Signing & Capabilities:
✓ Automatically manage signing
Team: [Your Apple ID]
```

### Production (Manual)
```
Signing & Capabilities:
Profile: com.presensi.app AppStore
Certificate: iOS Distribution
Team: [Your Apple ID]
```

## 🎨 App Icons Setup

### Icon Locations
```
ios/Runner/Assets.xcassets/AppIcon.appiconset/
```

### Required Sizes
| Size | Purpose |
|------|---------|
| 1024x1024 | AppStore |
| 180x180 | iPhone 6s Plus |
| 167x167 | iPad Pro (2nd gen) |
| 152x152 | iPad (3rd/4th gen) |
| 120x120 | iPhone 6s |
| 87x87 | Apple Watch |
| 80x80 | iPhone 5s |
| 76x76 | iPad (1st/2nd gen) |
| 58x58 | Apple Watch |
| 40x40 | iPad (1st/2nd gen) |
| 29x29 | Settings |

## 🚀 Build Settings

### Debug Configuration
- Optimization: None
- Debug symbols: Yes
- Strip symbols: No
- Code signing: Automatic

### Release Configuration
- Optimization: Aggressive
- Debug symbols: Yes (for crash reporting)
- Strip symbols: Yes (for App Store)
- Code signing: Distribution certificate

## 📋 Permissions (Info.plist)

### Location
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Aplikasi memerlukan akses lokasi untuk mendeteksi kehadiran Anda</string>

<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>Aplikasi memerlukan akses lokasi untuk fitur check-in/check-out</string>
```

### Camera
```xml
<key>NSCameraUsageDescription</key>
<string>Aplikasi memerlukan akses kamera untuk mengambil foto</string>
```

### Photo Library
```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>Aplikasi memerlukan akses perpustakaan foto</string>
```

## 🔄 Build Process Flow

```
1. flutter pub get
   ↓
2. ios/Podfile parsed
   ↓
3. CocoaPods install (pod install)
   ↓
4. Flutter framework built
   ↓
5. Native code compiled
   ↓
6. App code compiled
   ↓
7. Binary linked
   ↓
8. App bundle created
   ↓
9. Code signing (if release)
   ↓
10. .ipa created (if release)
```

## ⚙️ Advanced Configuration

### Custom Build Phases
Located in: `Target > Build Phases`

Standard Flutter build phases:
1. `[CP] Check Pods Manifest.lock`
2. `[CP] Copy Pod Resources`
3. `[CP-User] Copy Flutter Framework`
4. `[CP-User] Copy Flutter Assets`
5. `Run Flutter Build Script`
6. `[CP] Embed Pods Frameworks`

### Run Script Build Phase
```bash
"$FLUTTER_ROOT/packages/flutter_tools/bin/xcode_backend.sh" build
"$FLUTTER_ROOT/packages/flutter_tools/bin/xcode_backend.sh" embed_and_strip
```

### Linking Options
- `Mach-O Type`: Executable
- `Link-Time Optimization`: Yes (Release only)
- `Bitcode Enabled`: No (deprecated)

## 🌐 Network Configuration

### App Transport Security
Currently allows:
- All domains (for development)
- HTTPS only recommended for production

To restrict:
1. Open `ios/Runner/Info.plist`
2. Add `NSAppTransportSecurity` dictionary
3. Configure domain exceptions

## 📊 Performance Optimization

### Build Time Optimization
1. **Enable ccache**
   ```bash
   export CCACHE_SLOPPINESS=clang_index_store
   export CCACHE_FILECLONE=true
   ```

2. **Parallel compilation**
   - Xcode > Preferences > Build System
   - Select "Xcode 13.0+ or New Build System"

3. **Module import optimization**
   - Use `use_modular_headers!` in Podfile ✓

### App Size Optimization
1. Strip debug symbols in Release builds ✓
2. Enable Link Time Optimization ✓
3. Remove unused resources
4. Use asset compression

## 🐛 Debugging Configuration

### Console Logs
```swift
// In AppDelegate.swift
print("Debug message")
```

### LLDB Debugging
1. Set breakpoint in Xcode
2. Run on device/simulator
3. Pause and inspect variables

### Flutter DevTools
```bash
flutter attach
```

## 🔗 Related Configurations

### android/build.gradle.kts
- No direct impact on iOS build
- Keep versions consistent with iOS

### pubspec.yaml
- All dependencies must support iOS
- Check plugin iOS support requirements

### lib/main.dart
- Must support target iOS version
- Test on minimum iOS 11.0

## ✅ Configuration Checklist

- [ ] Bundle ID: `com.presensi.app`
- [ ] Minimum iOS: 11.0
- [ ] Team ID configured
- [ ] Signing certificate valid
- [ ] All permissions in Info.plist
- [ ] Icons in Assets.xcassets
- [ ] Launch screen configured
- [ ] Firebase GoogleService-Info.plist added
- [ ] Pods installed (`pod install`)
- [ ] No merge conflicts in Xcode

## 📞 Support Resources

- [iOS Configuration Reference](https://developer.apple.com/documentation/bundleresources/information_property_list)
- [Xcode Build Settings](https://developer.apple.com/documentation/xcode/build-settings-reference)
- [CocoaPods Documentation](https://cocoapods.org/docs)
- [Flutter iOS Platform Channel](https://flutter.dev/docs/development/platform-integration/ios)

---

**Last Updated**: January 2026
**Xcode Version**: 14.0+
**macOS Version**: 12.0+
