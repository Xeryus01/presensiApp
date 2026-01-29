# 🎯 INTEGRASI LOGO APLIKASI - PANDUAN LENGKAP

**Tanggal**: 25 Januari 2026  
**Logo**: Salib Kuning dengan Background Biru

---

## 📋 Overview

Logo Anda (salib kuning dengan background biru) akan menjadi app icon untuk aplikasi Presensi Digital.

---

## 🎨 Spesifikasi Logo

| Aspek | Detail |
|-------|--------|
| **Desain** | Salib kuning di background biru |
| **Format** | PNG dengan background (tidak perlu transparent) |
| **Aspect Ratio** | 1:1 (square) |
| **Colors** | Blue #003DA5 (background), Yellow #FFC000 (logo) |

---

## 📱 Struktur Folder Android

```
android/app/src/main/res/
├── mipmap-mdpi/
│   └── ic_launcher.png (48x48)
├── mipmap-hdpi/
│   └── ic_launcher.png (72x72)
├── mipmap-xhdpi/
│   └── ic_launcher.png (96x96)
├── mipmap-xxhdpi/
│   └── ic_launcher.png (144x144)
├── mipmap-xxxhdpi/
│   └── ic_launcher.png (192x192)
```

---

## 🔧 3 Cara Setup

### **Cara 1: Android Studio (PALING MUDAH)**

1. Buka project Flutter di Android Studio
2. Di Project panel (kiri), navigate ke: `android/app/src/main/res`
3. Klik kanan pada folder `res` → `New` → `Image Asset`
4. Dialog "Configure the New Asset" akan terbuka:
   - **Asset Type**: Pilih `Image`
   - **Image File**: Klik browse dan select gambar logo Anda
   - **Name**: Ubah ke `ic_launcher`
5. Android Studio otomatis akan:
   - Resize ke semua ukuran yang diperlukan (48, 72, 96, 144, 192 px)
   - Menempatkan di folder mipmap yang benar
6. Klik `Next` → `Finish`
7. Selesai! ✅

---

### **Cara 2: Online Icon Generator**

**Website**: https://romannurik.github.io/AndroidAssetStudio/icons-launcher.html

Steps:
1. Upload gambar logo Anda
2. Settings:
   - **Padding**: 10-15% (untuk margin di sekitar logo)
   - **Shape**: `None (Custom)`
   - **Color**: Keep as is
   - **Effects**: None
3. Klik `Download .zip`
4. Extract folder `res` dari zip
5. Copy semua folder mipmap ke `android/app/src/main/res/`
6. Replace file yang ada

---

### **Cara 3: Manual Image Editor (PALING DETAIL)**

Tools yang bisa digunakan:
- **Online**: Canva, Pixlr, Photopea
- **Desktop**: Photoshop, GIMP, Paint.NET
- **Command Line**: ImageMagick

Steps:

#### Menggunakan ImageMagick (Command Line)

```bash
cd C:\Users\BPS 1900\Documents\Android\presensi

# Resize ke semua ukuran yang diperlukan
magick logo_original.png -resize 48x48 android/app/src/main/res/mipmap-mdpi/ic_launcher.png
magick logo_original.png -resize 72x72 android/app/src/main/res/mipmap-hdpi/ic_launcher.png
magick logo_original.png -resize 96x96 android/app/src/main/res/mipmap-xhdpi/ic_launcher.png
magick logo_original.png -resize 144x144 android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png
magick logo_original.png -resize 192x192 android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png
```

#### Menggunakan Photoshop/GIMP

1. Buka gambar logo original
2. Buat 5 versi dengan resize:
   - Image → Scale Image → Set width/height ke ukuran yang diperlukan
   - Maintain aspect ratio
3. Export masing-masing sebagai PNG:
   - File → Export As → `ic_launcher.png`
4. Copy ke folder mipmap yang sesuai

---

## ✅ Verifikasi Setup

Setelah menambahkan icon, lakukan hal berikut:

### 1. Cek File Ada di Tempat yang Benar

```bash
cd android/app/src/main/res

# Periksa struktur folder
dir mipmap-*\ic_launcher.png
```

### 2. Verifikasi AndroidManifest.xml

Buka `android/app/src/main/AndroidManifest.xml`, pastikan ada:

```xml
<application
    android:label="Aplikasi Presensi"
    android:icon="@mipmap/ic_launcher">
```

✅ Sudah benar! Tidak perlu ubah.

### 3. Build dan Run Aplikasi

```bash
# Bersihkan build
flutter clean

# Download dependencies
flutter pub get

# Build dan install ke device/emulator
flutter run

# Atau untuk build APK
flutter build apk
```

### 4. Test di Device

- Uninstall aplikasi lama terlebih dahulu
- Install aplikasi baru
- Lihat home screen Android
- Periksa icon aplikasi - seharusnya sudah pakai logo baru

---

## 🎨 Tips Desain Icon

### ✅ Yang Baik

- Logo berada di center
- Ada padding/margin di sekitar logo (~10-15%)
- Warna contrast baik (kuning pada biru sangat bagus)
- Square aspect ratio 1:1
- Tidak ada transparency di background

### ❌ Yang Buruk

- Logo terlalu dekat ke edge (bisa terpotong)
- Terlalu banyak detail (sulit dilihat ukuran kecil)
- Warna terlalu gelap atau terlalu terang
- Tidak square (akan distort)

---

## 📱 iOS Setup (Optional)

Jika ingin juga update iOS icon:

1. Buka `ios/Runner/Assets.xcassets`
2. Klik `AppIcon`
3. Drag & drop gambar ke setiap slot:
   - iPhone Notification: 20x20, 40x40, 60x60
   - iPhone Spotlight: 40x40, 80x80, 120x120
   - iPhone App: 60x60, 120x120, 180x180
   - iPad: 29x29, 58x58, 87x87, 76x76, 152x152, 167x167
4. Xcode akan otomatis scale gambar

Atau gunakan tool online untuk iOS: https://www.appicon.co/

---

## 🔄 Update Splash Screen (Optional)

Jika ingin custom splash screen dengan logo:

1. Buka `android/app/src/main/res/drawable/launch_background.xml`
2. Update background dan logo
3. Atau gunakan `flutter_native_splash` package untuk kemudahan

---

## 📊 File Checklist

- [ ] Logo original disimpan (format PNG)
- [ ] Icon di-resize ke 5 ukuran berbeda
- [ ] File `ic_launcher.png` di semua folder mipmap
- [ ] AndroidManifest.xml sudah benar (verify)
- [ ] Flutter clean dilakukan
- [ ] App di-build ulang
- [ ] Cek di device - icon sudah update

---

## ⚡ Quick Build Commands

```bash
# Full rebuild
flutter clean && flutter pub get && flutter run

# Build APK untuk testing
flutter build apk --release

# Build APK untuk production
flutter build apk --release --split-per-abi

# Run di specific device
flutter devices  # list devices
flutter run -d <device-id>
```

---

## 🆘 Troubleshooting

### Icon tidak update setelah build

**Solusi**:
```bash
flutter clean
flutter pub get
flutter run
```

### Icon terlihat pixelated/buram

**Solusi**:
- Gunakan gambar resolution tinggi (min 192x192)
- ImageMagick bisa kurang baik, coba Photoshop/online tool

### Icon terpotong di salah satu device

**Solusi**:
- Pastikan logo tidak terlalu dekat dengan edge
- Tambah padding 10-15% di sekitar logo

### Gradle build error

**Solusi**:
```bash
flutter clean
cd android
./gradlew clean
cd ..
flutter pub get
flutter run
```

---

## 🎯 Next Steps

1. **Immediate**: Generate icon dan copy ke mipmap folders
2. **Test**: Build dan jalankan di emulator/device
3. **Verify**: Lihat icon di launcher
4. **Deploy**: Include logo dalam APK untuk production

---

**Status**: 🟡 Waiting for Icon Files in mipmap folders  
**Configuration**: ✅ Already correct (AndroidManifest.xml)  
**Recommended Method**: Android Studio Image Asset (paling mudah)

