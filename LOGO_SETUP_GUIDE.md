# 🎯 SETUP LOGO APLIKASI PRESENSI

Gambar logo Anda akan diintegrasikan sebagai app icon. Berikut step-by-step untuk setup:

## 📱 Ukuran Icon yang Diperlukan

Untuk Android, Anda perlu menyimpan file `ic_launcher.png` dengan ukuran berbeda di folder masing-masing:

| Folder | Ukuran DPI | Resolusi (px) | Ukuran File |
|--------|-----------|---------------|-----------|
| `mipmap-mdpi` | mdpi (160 dpi) | 48x48 | ~2KB |
| `mipmap-hdpi` | hdpi (240 dpi) | 72x72 | ~5KB |
| `mipmap-xhdpi` | xhdpi (320 dpi) | 96x96 | ~10KB |
| `mipmap-xxhdpi` | xxhdpi (480 dpi) | 144x144 | ~20KB |
| `mipmap-xxxhdpi` | xxxhdpi (640 dpi) | 192x192 | ~35KB |

## 🔧 Cara Setup (Option 1 - Manual di Android Studio)

1. Buka project di Android Studio
2. Klik kanan pada `res` folder → `New` → `Image Asset`
3. Pilih `Image` sebagai Asset Type
4. Browse dan select gambar logo Anda
5. Ubah nama menjadi `ic_launcher`
6. Android Studio akan otomatis generate ukuran yang diperlukan
7. Klik `Next` dan `Finish`

## 🔧 Cara Setup (Option 2 - Online Icon Generator)

1. Buka https://romannurik.github.io/AndroidAssetStudio/icons-launcher.html
2. Upload gambar logo Anda
3. Atur:
   - Name: `ic_launcher`
   - Shape: `None (Custom SVG)`
   - Color: `Keep as is`
   - Effects: `None`
4. Download hasilnya
5. Extract dan copy files ke folder `res` sesuai struktur

## 🔧 Cara Setup (Option 3 - Manual menggunakan Image Editor)

Jika Anda punya image editor (Photoshop, GIMP, atau online tool):

1. Buka gambar logo
2. Resize dengan maintaining aspect ratio ke:
   - 48x48 (mdpi)
   - 72x72 (hdpi)
   - 96x96 (xhdpi)
   - 144x144 (xxhdpi)
   - 192x192 (xxxhdpi)
3. Save sebagai PNG dengan nama `ic_launcher.png`
4. Copy ke folder masing-masing:
   - `android/app/src/main/res/mipmap-mdpi/ic_launcher.png`
   - `android/app/src/main/res/mipmap-hdpi/ic_launcher.png`
   - `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png`
   - `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png`
   - `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`

## ✅ Verifikasi

Setelah menyimpan icon:

1. Buka `android/app/src/main/AndroidManifest.xml`
2. Pastikan sudah ada:
   ```xml
   android:icon="@mipmap/ic_launcher"
   ```
3. Build dan run aplikasi:
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```
4. Periksa launcher icon di home screen Android

## 📝 AndroidManifest.xml Status

✅ Sudah konfigurasi dengan benar:
```xml
<application
    android:label="Aplikasi Presensi"
    android:icon="@mipmap/ic_launcher">
```

Jadi Anda hanya perlu:
1. Generate/resize gambar ke ukuran yang sesuai
2. Copy ke folder mipmap masing-masing
3. Build ulang aplikasi

## 🎨 Tips

- **Logo Background**: Gambar Anda sudah bagus dengan background biru, tapi pastikan tidak ada transparency di sisi yang tidak perlu
- **Aspect Ratio**: Pertahankan rasio 1:1 (square) untuk icon
- **Safe Area**: Pastikan logo utama berada di center, jangan sampai terpotong
- **Format**: Gunakan PNG dengan background (tidak perlu transparan)

## 🚀 iOS (Optional)

Jika Anda juga ingin set icon untuk iOS:

1. Buka `ios/Runner/Assets.xcassets/AppIcon.appiconset`
2. Buat icon dengan ukuran:
   - 20x20, 40x40, 60x60 (iPhone Notification)
   - 40x40, 80x80, 120x120 (iPhone Spotlight)
   - 60x60, 120x120, 180x180 (iPhone App)
   - 29x29, 58x58, 87x87 (iPad)
   - 76x76, 152x152, 167x167 (iPad)
3. Update `Contents.json` dengan file yang sesuai

---

**Dokumentasi**: [LOGO_SETUP.md](LOGO_SETUP.md)  
**Next Step**: Generate icon dan copy ke folder mipmap
