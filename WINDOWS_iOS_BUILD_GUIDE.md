# 🚀 Build iOS dari Windows - Panduan Lengkap

## ⚡ Solusi Terbaik: Gunakan Codemagic (Gratis!)

Codemagic adalah cloud service yang bisa build iOS dari Windows/Linux tanpa perlu Mac.

---

## 📋 Step-by-Step Codemagic Setup

### Step 1: Siapkan GitHub Repository

```bash
# Di Windows, pastikan project sudah di-push ke GitHub
git init
git add .
git commit -m "Initial commit"
git remote add origin https://github.com/YOUR_USERNAME/presensi.git
git branch -M main
git push -u origin main
```

**Atau jika sudah ada:**
```bash
git add .
git commit -m "iOS ready"
git push
```

---

### Step 2: Daftar Codemagic (Gratis)

1. Buka: https://codemagic.io
2. Click **"Sign up"**
3. Login dengan GitHub account
4. Authorize Codemagic untuk akses repositories

---

### Step 3: Setup Codemagic Project

1. **Dashboard** → **New app**
2. Pilih repository: **presensi**
3. Platform: **iOS**
4. Click **Configure**

---

### Step 4: Konfigurasi Build (Copy-Paste)

Di Codemagic, akan ada form untuk konfigurasi. Isi seperti ini:

**Build name:**
```
iOS Production Build
```

**Workflow name:**
```
ios-release
```

**Environment variables:**
Biarkan kosong (untuk sekarang)

**Xcode project:**
```
ios/Runner.xcodeproj
```

**Build configuration:**
```
Release
```

**Code signing:**
Pilih salah satu:
- ✓ **Automatic code signing** (paling mudah)
- Manual (jika punya certificate)

---

### Step 5: Setup Code Signing (PENTING!)

Di Codemagic > Project Settings > Code Signing:

#### Opsi A: Automatic (Recommended)
```
1. Click "Create new"
2. Connect Apple ID
3. Izinkan Codemagic akses
4. Codemagic akan auto-generate certificate
```

#### Opsi B: Manual (Jika punya Developer Account)
```
1. Upload Development Certificate (.p8)
2. Upload Provisioning Profile
3. Lengkapi identifiers
```

---

### Step 6: Jalankan Build

**Di Codemagic Dashboard:**

1. Click **Start new build**
2. Pilih workflow: **ios-release**
3. Click **Start build**

**Tunggu:** ~5-10 menit (first build lebih lama)

---

### Step 7: Download Hasil Build

Setelah build selesai:

```
Build artifacts:
├─ Runner.ipa (siap untuk App Store)
├─ Runner.app (debug info)
└─ build logs
```

**Download:**
1. Click **Artifacts**
2. Download `.ipa` file
3. Simpan di komputer

---

## 📱 Cara Install ke iPhone

### Metode 1: Transporter (Apple Official)

```
1. Download Transporter di Mac App Store (atau beli iMac second)
2. Atau gunakan: Application Loader (jika punya)
3. Upload .ipa ke App Store
```

### Metode 2: Testflight (Recommended)

```
1. Buka App Store Connect
2. Testers > Internal Testing
3. Upload .ipa
4. Kirim invite link ke iPhone
5. Install via Testflight app
```

### Metode 3: Direct Install (Tanpa App Store)

```
1. Install di iPhone:
   - Buka email invite dari Codemagic
   - Click install link
   - App akan install otomatis
```

---

## 🔧 File yang Perlu Disiapkan

### Pastikan di GitHub:

```
presensi/
├─ pubspec.yaml ✓
├─ lib/ ✓
├─ ios/ ✓
├─ android/ ✓
└─ .gitignore ✓
```

**Check:**
```bash
# Di Windows PowerShell
cd "C:\Users\BPS 1900\Documents\Android\presensi"
git status
git log --oneline -5
```

---

## ⚙️ Konfigurasi Codemagic (File)

Jika mau lebih kontrol, buat file: `codemagic.yaml`

```yaml
workflows:
  ios-release:
    name: iOS Release Build
    instance_type: mac_mini_m1
    environment:
      ios_signing:
        distributions:
          - app_store
    scripts:
      - name: Install dependencies
        script: |
          cd ios
          pod install
          cd ..
      
      - name: Build iOS
        script: |
          flutter build ios --release
    
    artifacts:
      - build/ios/iphoneos/*.ipa
      - build/ios/iphoneos/*.app

  ios-debug:
    name: iOS Debug Build
    instance_type: mac_mini_m1
    scripts:
      - name: Get dependencies
        script: flutter pub get
      
      - name: Build iOS Debug
        script: flutter build ios
    
    artifacts:
      - build/ios/Debug-iphonesimulator/*.app
```

Cara upload:
1. Simpan di root project: `codemagic.yaml`
2. Commit & push ke GitHub:
```bash
git add codemagic.yaml
git commit -m "Add Codemagic config"
git push
```

3. Codemagic akan otomatis detect file ini

---

## 📊 Flowchart Build iOS dari Windows

```
┌─────────────────────────────────────────┐
│  WINDOWS + CODEMAGIC BUILD FLOW          │
└─────────────────────────────────────────┘
         │
         ├─ Step 1: Setup GitHub
         │  └─ git push ke GitHub
         │
         ├─ Step 2: Register Codemagic
         │  └─ Sign up dengan GitHub
         │
         ├─ Step 3: Connect Repository
         │  └─ Authorize & pilih presensi
         │
         ├─ Step 4: Configure Build
         │  └─ Set iOS Release settings
         │
         ├─ Step 5: Setup Code Signing
         │  └─ Connect Apple ID (auto)
         │
         ├─ Step 6: Start Build
         │  └─ Click "Start build" (5-10 min)
         │
         ├─ Step 7: Download .ipa
         │  └─ Download dari Artifacts
         │
         ├─ Step 8: Upload ke App Store / TestFlight
         │  └─ Atau share ke tester
         │
         └─ ✅ Done! App ready
```

---

## 🎯 Build Commands (untuk Reference)

Meskipun tidak bisa run di Windows, ini commands yang Codemagic gunakan:

```bash
# Get dependencies
flutter pub get

# iOS setup
cd ios
pod install
cd ..

# Build release
flutter build ios --release

# Build debug
flutter build ios
```

---

## 💰 Codemagic Pricing

| Plan | Build Minutes/Bulan | Cost |
|------|-------------------|------|
| **Free** | 500 min | **$0** ✅ |
| Pro | 2000 min | $99 |
| Teams | Unlimited | $500+ |

**Cukup untuk:** 10-20 build per bulan

---

## 🆘 Troubleshooting

### Build Gagal: "Pod installation failed"
```
Solution di Codemagic:
1. Project Settings
2. Environment > CocoaPods
3. Update CocoaPods version
```

### Build Gagal: "Code signing error"
```
Solution:
1. Code Signing > Remove old
2. Create new > Connect Apple ID
3. Auto-generate certificates
```

### Build Timeout
```
Solution:
1. Kurangi artifact size
2. Clear build cache
3. Coba instance yang lebih besar
```

---

## ✅ Checklist

- [ ] GitHub account ready
- [ ] Repository (presensi) di GitHub
- [ ] Code sudah di-push
- [ ] Register Codemagic (free)
- [ ] Connect GitHub ke Codemagic
- [ ] Setup iOS workflow
- [ ] Configure code signing
- [ ] First build success ✓
- [ ] Download .ipa
- [ ] Ready untuk upload App Store

---

## 🚀 Timeline

```
Setup Codemagic:    10 menit
First build:        5-10 menit
Download .ipa:      2 menit
Upload TestFlight:  5 menit
─────────────────────────
Total:             ~30 menit (first time)
                   ~5 menit (next builds)
```

---

## 📞 Alternatif Lain

### GitHub Actions (Gratis, Lebih Manual)

Jika prefer GitHub Actions instead:

1. Create: `.github/workflows/ios-build.yml`
2. Add configuration
3. Push ke GitHub
4. Actions akan auto-run

**Kelebihan:** Free, in GitHub  
**Kekurangan:** Setup lebih ribet

---

### EAS Build (dari Expo)

1. Daftar: https://eas.build
2. Setup: `eas build --platform ios --auto`
3. Build & download

**Kelebihan:** Simple, reliable  
**Kekurangan:** Perlu Expo account

---

## 🎁 Pro Tips

### Auto-build setiap push:
```yaml
# Di codemagic.yaml
triggering:
  events:
    - push
    - pull_request
  branch:
    include_patterns:
      - main
      - develop
```

### Notify ke email setelah build:
```yaml
publishing:
  email:
    recipients:
      - your_email@gmail.com
    notify:
      success: true
      failure: true
```

### Upload otomatis ke TestFlight:
```yaml
publishing:
  app_store_connect:
    auth: API_KEY
    submit_to_testflight: true
```

---

## 📝 Quick Summary

**Untuk Windows user yang mau build iOS:**

1. ✅ Gunakan **Codemagic** (gratis & mudah)
2. ✅ Push code ke GitHub
3. ✅ Setup di Codemagic dashboard
4. ✅ Click "Start build"
5. ✅ Download .ipa file
6. ✅ Upload ke App Store atau TestFlight

**Tidak perlu Mac!** 🎉

---

## 🔗 Resources

- Codemagic Docs: https://docs.codemagic.io/
- Flutter iOS Build: https://flutter.dev/docs/deployment/ios
- App Store Connect: https://appstoreconnect.apple.com/

---

**Butuh bantuan?** Aku bisa help setup Codemagic step-by-step! 😊
