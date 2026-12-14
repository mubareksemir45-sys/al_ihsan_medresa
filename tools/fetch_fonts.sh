#!/usr/bin/env bash
# Downloads Noto Sans Ethiopic and Noto Naskh Arabic into assets/fonts (build-time only;
# the finished APK contains the fonts and needs no internet).
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p assets/fonts
N=https://github.com/notofonts/notofonts.github.io/raw/main/fonts
G=https://github.com/google/fonts/raw/main/ofl
fail=0
get() {
  out="assets/fonts/$1"; shift
  if [ -s "$out" ]; then echo "exists $out"; return 0; fi
  for u in "$@"; do
    if curl -fsSL --retry 3 -o "$out" "$u" && [ -s "$out" ]; then echo "OK $out <- $u"; return 0; fi
  done
  echo "FAILED $out"; fail=1
}
for w in Regular Bold; do
  get "NotoSansEthiopic-$w.ttf" \
    "$N/NotoSansEthiopic/hinted/ttf/NotoSansEthiopic-$w.ttf" \
    "$N/NotoSansEthiopic/full/ttf/NotoSansEthiopic-$w.ttf" \
    "$G/notosansethiopic/NotoSansEthiopic%5Bwdth%2Cwght%5D.ttf"
  get "NotoNaskhArabic-$w.ttf" \
    "$N/NotoNaskhArabic/hinted/ttf/NotoNaskhArabic-$w.ttf" \
    "$N/NotoNaskhArabic/full/ttf/NotoNaskhArabic-$w.ttf" \
    "$G/notonaskharabic/NotoNaskhArabic%5Bwght%5D.ttf"
done
exit $fail
