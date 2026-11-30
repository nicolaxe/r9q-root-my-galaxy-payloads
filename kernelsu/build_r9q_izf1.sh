#!/usr/bin/env bash
# Build only the exact r9q IZF1 external module; never build or flash a kernel.
set -euo pipefail

PROFILE="r9q-G990B2XXSJIZF1"
RELEASE="5.4.289-qgki-32192773-abG990B2XXSJIZF1"
KSU_COMMIT="b0bc817b4e966aa6aa830834eaf6ef765d821d40"
CONFIG_SHA256="fd369e427a86b090804569381ccceb5c136fe2045908efab554edc16bac799a5"

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)
KERNELSU_SRC=${KERNELSU_SRC:-"$REPO_ROOT/sources/KernelSU"}
KERNEL_SRC=${KERNEL_SRC:-"$REPO_ROOT/kernel-src"}
CLANG_DIR=${CLANG_DIR:-"$REPO_ROOT/clang-r383902b1"}
TARGET_CONFIG=${TARGET_CONFIG:-"$SCRIPT_DIR/configs/$PROFILE.config"}
OUTPUT=${OUTPUT:-"$SCRIPT_DIR/${PROFILE}_kernelsu.ko"}
JOBS=${JOBS:-2}

for path in "$KERNELSU_SRC" "$KERNEL_SRC" "$TARGET_CONFIG"; do
    [[ -e $path ]] || { printf 'Missing build input: %s\n' "$path" >&2; exit 1; }
done
[[ -x $CLANG_DIR/bin/clang && -x $CLANG_DIR/bin/llvm-strip ]] || {
    printf 'Set CLANG_DIR to the Samsung r383902b1 toolchain.\n' >&2
    exit 1
}
[[ $(git -C "$KERNELSU_SRC" rev-parse HEAD) == "$KSU_COMMIT" ]] || {
    printf 'KernelSU must be v3.2.5 at %s with the r9q patch applied.\n' "$KSU_COMMIT" >&2
    exit 1
}
printf '%s  %s\n' "$CONFIG_SHA256" "$TARGET_CONFIG" | sha256sum -c -
"$CLANG_DIR/bin/clang" --version | sed -n '1p'

cp "$TARGET_CONFIG" "$KERNEL_SRC/.config"
export PATH="$CLANG_DIR/bin:$PATH"
export KSU_VERSION_CODE=32525
export KSU_VERSION_NAME=3.2.5
MAKE_ARGS=(
    -C "$KERNEL_SRC"
    ARCH=arm64
    LLVM=1
    LLVM_IAS=1
    CROSS_COMPILE=aarch64-linux-gnu-
    CLANG_TRIPLE=aarch64-linux-gnu-
    DISABLE_WRAPPER=1
)

# Prepare generated headers only. Missing Module.symvers is intentional: the
# late loader resolves firmware symbols through kallsyms and needs no CRCs.
make -j"$JOBS" "${MAKE_ARGS[@]}" olddefconfig modules_prepare
printf '%s\n' "$RELEASE" > "$KERNEL_SRC/include/config/kernel.release"
printf '#define UTS_RELEASE "%s"\n' "$RELEASE" > "$KERNEL_SRC/include/generated/utsrelease.h"

make -j"$JOBS" "${MAKE_ARGS[@]}" \
    M="$KERNELSU_SRC/kernel" \
    CONFIG_KSU=m \
    CONFIG_KSU_SAMSUNG_KDP=y \
    CONFIG_KSU_SAMSUNG_KDP_NATIVE_PUT_CRED=y \
    CONFIG_KSU_SAMSUNG_RKP=y \
    CONFIG_KSU_SAMSUNG_DEFEX=y \
    CONFIG_KSU_SAMSUNG_NO_PATCH_TEXT=y \
    KSU_VERSION=32525 \
    KBUILD_MODPOST_WARN=1 \
    modules

MODULE="$KERNELSU_SRC/kernel/kernelsu.ko"
[[ -f $MODULE ]] || { printf 'Module build did not produce %s\n' "$MODULE" >&2; exit 1; }
[[ $(cat "$KERNEL_SRC/include/config/kernel.release") == "$RELEASE" ]]
"$CLANG_DIR/bin/llvm-readelf" -p .modinfo "$MODULE" | grep -F "vermagic=$RELEASE" >/dev/null

mkdir -p "$(dirname -- "$OUTPUT")" "$KERNELSU_SRC/userspace/ksud/bin/aarch64"
"$CLANG_DIR/bin/llvm-strip" --strip-debug -o "$OUTPUT.tmp" "$MODULE"
mv "$OUTPUT.tmp" "$OUTPUT"
cp "$OUTPUT" "$KERNELSU_SRC/userspace/ksud/bin/aarch64/${PROFILE}_kernelsu.ko"
sha256sum "$OUTPUT" "$KERNELSU_SRC/userspace/ksud/bin/aarch64/${PROFILE}_kernelsu.ko"
printf 'Built %s. Run the ELF/runtime-symbol audit before publishing.\n' "$OUTPUT"
