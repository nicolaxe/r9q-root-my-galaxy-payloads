# Exact r9q KernelSU late-load artifacts

These artifacts are only for `SM-G990B2` running `G990B2XXSJIZF1` with kernel
`5.4.289-qgki-32192773-abG990B2XXSJIZF1`.

| File | Size | SHA-256 |
| --- | ---: | --- |
| `r9q-G990B2XXSJIZF1_kernelsu.ko` | 311432 | `769e178b36ab2cd0d469a1bca8ad418443bbb006ac8ea7220584d1c023ee4080` |
| `ksud-r9q-G990B2XXSJIZF1` | 4864536 | `ffcdc6e120f43e16ca094c4415dee5c1056ebd4db45e7959039ef64b29b1f273` |

`ksud` is KernelSU v3.2.5 (`32525`) for arm64 Android. Its compressed embedded
module was decompressed during validation and matched the shipped KO exactly.
The standalone KO is retained for auditing; Root My Galaxy downloads only the
matching `ksud`, whose `late-load` command loads the embedded asset.

## Source patch

Apply the complete patch to KernelSU v3.2.5 at commit
`b0bc817b4e966aa6aa830834eaf6ef765d821d40`:

```sh
git checkout b0bc817b4e966aa6aa830834eaf6ef765d821d40
git apply /path/to/this/repo/kernelsu/patches/KernelSU-v3.2.5-samsung-kdp-rkp-defex.patch
```

For this target the patch uses the firmware-native `put_cred()` implementation
and `CONFIG_KSU_SAMSUNG_NO_PATCH_TEXT=y`. It does not patch live kernel text or
the syscall table. KDP/RKP/DEFEX integration and the late-load staging changes
are included in the same patch.

## Build the exact module

Use the Samsung `G990B2XXSJIZF1` kernel source and Android clang r383902b1. The
script runs only `olddefconfig modules_prepare` and an external-module build; it
never builds or flashes a complete kernel.

```sh
KERNELSU_SRC=/path/to/patched/KernelSU \
KERNEL_SRC=/path/to/G990B2XXSJIZF1/kernel-source \
CLANG_DIR=/path/to/clang-r383902b1 \
  bash kernelsu/build_r9q_izf1.sh
```

The target configuration is pinned in
`configs/r9q-G990B2XXSJIZF1.config`. Expected vermagic:

```text
5.4.289-qgki-32192773-abG990B2XXSJIZF1 SMP preempt mod_unload modversions aarch64
```

The late loader resolves symbols through kallsyms. `__versions` is empty while
`.symtab` and `.strtab` are intentionally retained.

## Audit against recovered firmware symbols

Install `pyelftools`, recover the target `vmlinux.elf` and target-derived
`Module.symvers`, then run:

```sh
python3 kernelsu/tools/audit_module_against_target.py \
  kernelsu/r9q-G990B2XXSJIZF1_kernelsu.ko \
  /path/to/G990B2XXSJIZF1/vmlinux.elf \
  /path/to/G990B2XXSJIZF1/Module.symvers \
  --manual-relocation
```

`extract_target_symvers.py` supports this firmware's 24-byte absolute
`kernel_symbol` entries. The recorded audit recovered 13,689 target CRCs and
found 184 undefined module imports, all present in the target ELF. Thirty-eight
are intentionally resolved through kallsyms instead of conventional exports.
Runtime/kprobe symbols, `.cfi_jt` variants, non-debug relocations, and the absence
of `faccessat2` were checked separately.

## Build the matching ksud

Copy the audited KO to
`userspace/ksud/bin/aarch64/r9q-G990B2XXSJIZF1_kernelsu.ko` in the patched
KernelSU tree. With Android NDK r27d and Rust `cargo-ndk` configured:

```sh
export KSU_VERSION_CODE=32525 KSU_VERSION_NAME=3.2.5
cargo ndk -t arm64-v8a check
cargo ndk -t arm64-v8a clippy
cargo fmt --check
cargo ndk -t arm64-v8a build --release
```

Publish `target/aarch64-linux-android/release/ksud` as
`ksud-r9q-G990B2XXSJIZF1` and keep it paired with the audited module.

**Hardware late-load testing remains pending.** Build and static archive checks
do not prove SELinux, seccomp, mount, KDP, or late-load runtime correctness.
