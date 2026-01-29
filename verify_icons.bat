@echo off
REM Script untuk verifikasi icon files sudah di tempat yang benar
REM Jalankan dari project root: verify_icons.bat

echo Checking icon files in mipmap folders...
echo.

set "found=0"

if exist "android\app\src\main\res\mipmap-mdpi\ic_launcher.png" (
    echo [OK] mipmap-mdpi\ic_launcher.png exists
    set /a found+=1
) else (
    echo [MISSING] mipmap-mdpi\ic_launcher.png
)

if exist "android\app\src\main\res\mipmap-hdpi\ic_launcher.png" (
    echo [OK] mipmap-hdpi\ic_launcher.png exists
    set /a found+=1
) else (
    echo [MISSING] mipmap-hdpi\ic_launcher.png
)

if exist "android\app\src\main\res\mipmap-xhdpi\ic_launcher.png" (
    echo [OK] mipmap-xhdpi\ic_launcher.png exists
    set /a found+=1
) else (
    echo [MISSING] mipmap-xhdpi\ic_launcher.png
)

if exist "android\app\src\main\res\mipmap-xxhdpi\ic_launcher.png" (
    echo [OK] mipmap-xxhdpi\ic_launcher.png exists
    set /a found+=1
) else (
    echo [MISSING] mipmap-xxhdpi\ic_launcher.png
)

if exist "android\app\src\main\res\mipmap-xxxhdpi\ic_launcher.png" (
    echo [OK] mipmap-xxxhdpi\ic_launcher.png exists
    set /a found+=1
) else (
    echo [MISSING] mipmap-xxxhdpi\ic_launcher.png
)

echo.
echo Total icon files found: %found%/5

if %found% equ 5 (
    echo.
    echo [SUCCESS] All icon files are in place!
    echo You can now run: flutter clean && flutter run
) else (
    echo.
    echo [WARNING] Some icon files are missing.
    echo Please ensure all 5 files are copied to their respective mipmap folders.
)

pause
