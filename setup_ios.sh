#!/bin/bash

# iOS Build Setup Script untuk Presensi App
# Jalankan: bash setup_ios.sh

set -e  # Exit on error

echo "=========================================="
echo "iOS Setup untuk Presensi App"
echo "=========================================="
echo ""

# Colors untuk output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo -e "${RED}Error: Script ini hanya bisa dijalankan di macOS${NC}"
    exit 1
fi

# Check if Xcode is installed
if ! xcode-select -p &> /dev/null; then
    echo -e "${RED}Error: Xcode tidak ditemukan. Silakan install dari App Store${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Xcode ditemukan${NC}"

# Check if Flutter is installed
if ! command -v flutter &> /dev/null; then
    echo -e "${RED}Error: Flutter tidak ditemukan di PATH${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Flutter ditemukan${NC}"

# Check if CocoaPods is installed
if ! command -v pod &> /dev/null; then
    echo -e "${YELLOW}! CocoaPods tidak ditemukan. Installing...${NC}"
    sudo gem install cocoapods
else
    echo -e "${GREEN}✓ CocoaPods ditemukan${NC}"
fi

# Get Flutter version
FLUTTER_VERSION=$(flutter --version | head -1)
echo "Flutter Version: $FLUTTER_VERSION"
echo ""

# Step 1: Clean everything
echo -e "${YELLOW}Step 1: Cleaning...${NC}"
flutter clean
cd ios
rm -rf Pods Podfile.lock
cd ..
echo -e "${GREEN}✓ Clean selesai${NC}"
echo ""

# Step 2: Get dependencies
echo -e "${YELLOW}Step 2: Getting dependencies...${NC}"
flutter pub get
echo -e "${GREEN}✓ Dependencies downloaded${NC}"
echo ""

# Step 3: Update iOS pods
echo -e "${YELLOW}Step 3: Installing CocoaPods dependencies...${NC}"
cd ios
pod install --repo-update
cd ..
echo -e "${GREEN}✓ CocoaPods updated${NC}"
echo ""

# Step 4: Run flutter doctor
echo -e "${YELLOW}Step 4: Running flutter doctor...${NC}"
flutter doctor -v
echo ""

echo -e "${GREEN}=========================================="
echo "Setup Selesai!"
echo "=========================================="
echo ""
echo "Langkah selanjutnya:"
echo ""
echo "1. Development Build (Simulator):"
echo "   flutter run"
echo ""
echo "2. Development Build (Device):"
echo "   flutter run -d <device_id>"
echo ""
echo "3. Release Build:"
echo "   flutter build ios --release"
echo ""
echo "4. Open in Xcode:"
echo "   open ios/Runner.xcworkspace"
echo ""
echo "=========================================="
