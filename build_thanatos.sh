#!/bin/bash
# Build the Thanatos kernel.
# usage: ./build_thanatos.sh [variant]   (default ksun)
#   vanilla  no root
#   ksu      KernelSU (tiann) built in
#   ksun     KernelSU Next built in (SUSFS is loaded as a module by ksud)
#   sukisu   SukiSU Ultra built in (SUSFS is loaded as a module by ksud)
#   add -perm to any of them (e.g. sukisu-perm) for SELinux always permissive
# Needs an Android clang in PATH or CLANG_DIR (tested: AOSP clang-r547379, clang 20).
# The root variants live in submodules; drivers/kernelsu is a symlink this script points
# at the right one, so build variants one after another, not in parallel.
set -e
V=${1:-ksun}
cd "$(dirname "$0")"
[ -n "$CLANG_DIR" ] && export PATH="$CLANG_DIR/bin:$PATH"
command -v clang >/dev/null || { echo "clang not found: set CLANG_DIR" >&2; exit 1; }
export ARCH=arm64 LLVM=1 LLVM_IAS=1
export KBUILD_BUILD_USER=${KBUILD_BUILD_USER:-Hima} KBUILD_BUILD_HOST=${KBUILD_BUILD_HOST:-Thanatos}
root() { [ -f "$1/kernel/Kconfig" ] || git submodule update --init "$1"; ln -sfn "../$1/kernel" drivers/kernelsu; }
case "${V%-perm}" in
  vanilla) FR="thanatos.config vanilla.config" ;;
  ksu)     root KernelSU; FR="ksuo.config thanatos.config" ;;
  ksun)    root KernelSU-Next; FR="ksu.config thanatos.config" ;;
  sukisu)  root SukiSU-Ultra; FR="sukisu.config thanatos.config" ;;
  *) echo "unknown variant $V" >&2; exit 1 ;;
esac
case "$V" in *-perm) FR="$FR permissive.config" ;; esac
O=out/$V
make O=$O a55x_defconfig $FR
make O=$O LOCALVERSION= -j"$(nproc)"
echo "Image: $O/arch/arm64/boot/Image"
