#!/usr/bin/env bash
# Creates the Android platform folder (if missing), sets the app name, and fetches fonts.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ ! -d android ]; then
  tmp="$(mktemp -d)"
  flutter create --platforms=android --org org.alihsan --project-name al_ihsan_madrasa "$tmp/scaffold"
  cp -r "$tmp/scaffold/android" ./android
fi
sed -i 's|android:label="[^"]*"|android:label="አል-ኢሕሳን"|' android/app/src/main/AndroidManifest.xml
bash tools/fetch_fonts.sh
