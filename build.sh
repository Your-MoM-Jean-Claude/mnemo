#!/bin/bash
set -e

BUNDLE_ID="com.jirifilipec.arena"
TEAM_ID="4SK4LT94PV"
SCHEME="Arena"

# Xcode projekt se v repu nedrží — vyrobí se z project.yml. Bez Macu se .pbxproj
# nedá rozumně udržovat, tohle je jediná cesta, jak mít projekt pod kontrolou.
#
# XcodeGen NEinstalujeme přes brew: image Codemagicu má Homebrew Cellar rozbitý
# (`is not a directory`) a nedá se to spolehlivě opravit. Stáhneme hotovou
# binárku napřímo z GitHub releases do /tmp (vždy zapisovatelné). Brew zůstává
# jen jako záloha, kdyby stažení selhalo.
XCODEGEN=""
if command -v xcodegen >/dev/null 2>&1; then
  XCODEGEN="xcodegen"
else
  echo "Stahuji XcodeGen napřímo z GitHub releases…"
  XG_VER="2.46.0"
  if curl -fsSL -o /tmp/xcodegen.zip \
       "https://github.com/yonaskolb/XcodeGen/releases/download/${XG_VER}/xcodegen.zip"; then
    rm -rf /tmp/xcodegen-dist
    unzip -q -o /tmp/xcodegen.zip -d /tmp/xcodegen-dist
    XCODEGEN="$(find /tmp/xcodegen-dist -type f -name xcodegen | head -1)"
    chmod +x "$XCODEGEN" 2>/dev/null || true
  fi
  if [ -z "$XCODEGEN" ] || [ ! -x "$XCODEGEN" ]; then
    echo "Stažení selhalo — zkouším brew…"
    brew install xcodegen && XCODEGEN="xcodegen"
  fi
fi

[ -n "$XCODEGEN" ] || { echo "XcodeGen se nepodařilo zprovoznit"; exit 1; }
echo "XcodeGen: $XCODEGEN"
"$XCODEGEN" generate --spec project.yml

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
