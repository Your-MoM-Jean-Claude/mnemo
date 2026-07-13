#!/bin/bash
# Ruční podepisování. Automatika (`fetch-signing-files`, `use-profiles`) na tomhle
# účtu opakovaně selhává — viz paměť codemagic_deployment.md. Nesahat.
set -e

keychain initialize

echo "$CM_CERTIFICATE" | base64 --decode > /tmp/cert.p12
KEYCHAIN=$(security default-keychain | xargs)
security import /tmp/cert.p12 -k "$KEYCHAIN" -P "$CM_CERTIFICATE_PASSWORD" -T /usr/bin/codesign -A

# Schválně NE $PROVISIONING_PROFILE: ta proměnná je v env groupě `app-store`
# obsazená profilem pro Mnemo. Aréna má vlastní bundle ID, a tedy i vlastní profil.
if [ -z "$ARENA_PROVISIONING_PROFILE" ]; then
  echo "Chybí ARENA_PROVISIONING_PROFILE (base64 .mobileprovision pro com.jirifilipec.arena)"
  exit 1
fi

PROFILES_DIR="$HOME/Library/MobileDevice/Provisioning Profiles"
mkdir -p "$PROFILES_DIR"
echo "$ARENA_PROVISIONING_PROFILE" | base64 --decode > "$PROFILES_DIR/arena.mobileprovision"

PROFILE_UUID=$(security cms -D -i "$PROFILES_DIR/arena.mobileprovision" 2>/dev/null | plutil -extract UUID raw -)
echo "Profile UUID: $PROFILE_UUID"
