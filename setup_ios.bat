@echo off
REM Windows Script untuk Setup iOS (dari Mac remote)
REM Catatan: iOS build hanya bisa dilakukan di macOS

setlocal enabledelayedexpansion

echo ==========================================
echo iOS Build Instructions for Windows
echo ==========================================
echo.
echo Catatan Penting:
echo - iOS app hanya bisa di-build di macOS
echo - Anda memerlukan Mac dengan Xcode terinstall
echo.

REM Check if Flutter is installed
flutter --version >nul 2>&1
if errorlevel 1 (
    echo Error: Flutter tidak ditemukan. Silakan install Flutter terlebih dahulu.
    pause
    exit /b 1
)

echo Flutter Version:
flutter --version
echo.

REM Clean
echo Step 1: Cleaning...
flutter clean
echo.

REM Get dependencies
echo Step 2: Getting dependencies...
flutter pub get
echo.

echo ==========================================
echo Setup Selesai!
echo ==========================================
echo.
echo Langkah Selanjutnya di macOS:
echo.
echo 1. Transfer project ke Mac (gunakan git, scp, atau USB)
echo.
echo 2. Di Mac, jalankan:
echo    bash setup_ios.sh
echo.
echo 3. Atau manual:
echo    cd ios
echo    pod install --repo-update
echo    cd ..
echo    flutter run
echo.
echo 4. Untuk Release Build:
echo    flutter build ios --release
echo.
echo ==========================================
pause
