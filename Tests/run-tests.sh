#!/usr/bin/env bash
# Mnemo Study logic tests. Works on Windows (Git Bash + Swift toolchain) and macOS.
#   bash Tests/run-tests.sh
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v swiftc >/dev/null && [ -n "${LOCALAPPDATA:-}" ]; then
  TC=$(ls -d "$(cygpath -u "$LOCALAPPDATA")"/Programs/Swift/Toolchains/*/usr/bin | tail -1)
  export PATH="$TC:$PATH"
fi
PY=python3; python3 -c "" 2>/dev/null || PY=python

BUILD="${TMPDIR:-/tmp}/mnemo-tests"
rm -rf "$BUILD"; mkdir -p "$BUILD/src"

# 1) every Swift file must at least parse (catches stray text)
bad=0
while IFS= read -r f; do
  out=$(swiftc -parse "$f" 2>&1 || true)
  if [ -n "$out" ]; then echo "=== parse error: $f"; echo "$out" | head -8; bad=1; fi
done < <(find MnemoStudy -name "*.swift")
[ $bad -eq 0 ] && echo "parse gate: OK ($(find MnemoStudy -name '*.swift' | wc -l) files)"

# 2) logic tests
"$PY" Tests/prepare.py "$(pwd)" "$BUILD/src"
EXE="$BUILD/mnemo-tests"; [ "$(uname -o 2>/dev/null)" = "Msys" ] && EXE="$EXE.exe"
swiftc -O -o "$EXE" "$BUILD"/src/*.swift Tests/Shims.swift Tests/main.swift 2>&1 | grep -v "warning:" | grep -E "error|note" -A3 || true
[ -f "$EXE" ] || { echo "test build failed"; exit 1; }
"$EXE"
exit $bad
