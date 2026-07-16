#!/bin/bash
set -e

BUNDLE_ID="com.jirifilipec.arena"
TEAM_ID="4SK4LT94PV"
SCHEME="Arena"

# Xcode projekt se v repu nedrží — vyrobí se z project.yml. Bez Macu se .pbxproj
# nedá rozumně udržovat, tohle je jediná cesta, jak mít projekt pod kontrolou.
#
# Instalace XcodeGenu musí být odolná: image Codemagicu občas nechá v Cellaru
# rozbitý zbytek (soubor tam, kde má být složka) a `brew install` na něm spadne
# s „is not a directory". Proto úklid + záložní pokus + tvrdá kontrola na konci.
if ! command -v xcodegen >/dev/null 2>&1; then
  echo "Instaluju XcodeGen…"
  brew install xcodegen || {
    echo "brew install selhal — čistím rozbitý Cellar a zkouším znovu…"
    rm -rf "$(brew --cellar 2>/dev/null)/xcodegen" /opt/homebrew/Cellar/xcodegen 2>/dev/null || true
    brew install --force xcodegen
    brew link --overwrite xcodegen 2>/dev/null || true
  }
fi
command -v xcodegen >/dev/null 2>&1 || { echo "XcodeGen se nepodařilo zprovoznit"; exit 1; }

xcodegen generate --spec project.yml

PROFILES_DIR="$HOME/Library/MobileDevice/Provisioning Profiles"
PROFILE_UUID=$(security cms -D -i "$PROFILES_DIR/arena.mobileprovision" 2>/dev/null | plutil -extract UUID raw -)

# Export plist se skládá PlistBuddym. Heredoc v YAML nefunguje (`<<` je YAML
# merge key), a proto je všechna logika tady v .sh a ne v codemagic.yaml.
rm -f /tmp/export.plist
/usr/libexec/PlistBuddy -c "Add :method string app-store" /tmp/export.plist
/usr/libexec/PlistBuddy -c "Add :teamID string $TEAM_ID" /tmp/export.plist
/usr/libexec/PlistBuddy -c "Add :signingStyle string manual" /tmp/export.plist
/usr/libexec/PlistBuddy -c "Add :signingCertificate string Apple Distribution" /tmp/export.plist
/usr/libexec/PlistBuddy -c "Add :provisioningProfiles dict" /tmp/export.plist
/usr/libexec/PlistBuddy -c "Add :provisioningProfiles:$BUNDLE_ID string $PROFILE_UUID" /tmp/export.plist

agvtool new-version -all "$PROJECT_BUILD_NUMBER"

xcodebuild archive \
  -project "Arena.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration Release \
  -archivePath /tmp/Arena.xcarchive \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="Apple Distribution" \
  PROVISIONING_PROFILE="$PROFILE_UUID" \
  DEVELOPMENT_TEAM="$TEAM_ID"

mkdir -p build/ios/ipa
xcodebuild -exportArchive \
  -archivePath /tmp/Arena.xcarchive \
  -exportPath build/ios/ipa/ \
  -exportOptionsPlist /tmp/export.plist
