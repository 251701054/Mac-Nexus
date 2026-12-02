#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -version
xcodebuild -project NotchApp/NotBoringNotch.xcodeproj -scheme NotBoringNotch -configuration Release -derivedDataPath .build/NotchApp -destination 'generic/platform=macOS' CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= ENABLE_HARDENED_RUNTIME=NO build
product=".build/NotchApp/Build/Products/Release/Mac Nexus.app"
codesign --verify --deep --strict "$product"
mkdir -p dist
stage=$(mktemp -d dist/.notch-build.XXXXXX)
ditto "$product" "$stage/Mac Nexus.app"
if [[ -d "dist/Mac Nexus.app" ]]; then
    mv "dist/Mac Nexus.app" "$stage/previous.app"
fi
if ! mv "$stage/Mac Nexus.app" "dist/Mac Nexus.app"; then
    if [[ -d "$stage/previous.app" ]]; then mv "$stage/previous.app" "dist/Mac Nexus.app"; fi
    exit 1
fi
echo "Built dist/Mac Nexus.app"
