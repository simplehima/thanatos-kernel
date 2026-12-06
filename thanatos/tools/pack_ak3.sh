#!/bin/bash
# Pack a built kernel into a flashable AnyKernel3 zip.
#
# usage: thanatos/tools/pack_ak3.sh <variant> <version> [AnyKernel3 dir]
#   variant: vanilla | ksu | ksun | sukisu, each optionally with -perm
#            (out/<variant> built by build_thanatos.sh; -perm = SELinux always permissive)
#   example: thanatos/tools/pack_ak3.sh sukisu-perm v1.2
#
# Uses out/<variant>/arch/arm64/boot/Image and thanatos/anykernel.sh.
# Without an AnyKernel3 dir it clones osm0sis/AnyKernel3 into out/AnyKernel3.
# The zip lands in out/.
set -eu
V=${1:?variant, e.g. ksun or sukisu-perm}; VER=${2:?version, e.g. v1.2}; AK=${3:-}
cd "$(dirname "$0")/../.."
IMG=out/$V/arch/arm64/boot/Image
[ -f "$IMG" ] || { echo "no $IMG: build the $V variant first" >&2; exit 1; }
if [ -z "$AK" ]; then
  AK=out/AnyKernel3
  [ -d "$AK" ] || git clone -q --depth=1 https://github.com/osm0sis/AnyKernel3 "$AK"
fi
KV=$(strings "$IMG" | grep -m1 -oE 'Linux version [0-9.]+' | awk '{print $3}')
case "${V%-perm}" in
  vanilla) TAG=Vanilla ;;
  ksu) TAG=KSU ;;
  ksun) TAG=KSUN ;;
  sukisu) TAG=SukiSU ;;
  *) echo "unknown variant $V" >&2; exit 1 ;;
esac
case "$V" in *-perm) TAG=$TAG-Permissive ;; esac
ZIP=$PWD/out/Thanatos-$VER-$KV-$TAG-A55-$(date +%Y%m%d).zip
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp -r "$AK"/. "$W"/
rm -rf "$W"/.git "$W"/.github "$W"/README.md
cp thanatos/anykernel.sh "$W"/anykernel.sh
cp "$IMG" "$W"/Image
rm -f "$ZIP"; (cd "$W" && zip -qr9 "$ZIP" .)
sha256sum "$ZIP"
