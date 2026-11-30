# Root My Galaxy payloads for Galaxy S21 FE 5G (r9q)

This is a clean, single-target payload repository for Root My Galaxy. It follows
the upstream `Root-My-Galaxy-Payloads` directory and schema-v3 feed layout, but
contains no other device profiles, hardware logs, firmware dumps, or app source.

## Exact target

- Device: Samsung Galaxy S21 FE 5G, `SM-G990B2` (Snapdragon 888)
- Firmware: `G990B2XXSJIZF1`
- Kernel: `5.4.289-qgki-32192773-abG990B2XXSJIZF1`
- App route: `APP_PAYLOAD` through an authorized ADB/Shizuku shell bridge
- Root route: configfs -> pipe physical read/write -> workqueue usermode helper
- KernelSU: v3.2.5, version code `32525`, exact-build late-load module

Do not substitute another firmware merely because its model or `5.4.289` base
version matches. The native payload enforces the full fingerprint and release.

## Repository layout

```text
artifacts/r9q-G990B2XXSJIZF1/  compiled app payload consumed by the app
kernelsu/                     exact KO, matching ksud, source patch and builds
src/                          exploit and bootstrap-helper source
support/targets-v3.json        single-target application feed
scripts/                      offline configuration and validation tools
```

## Configure and publish

The app requires absolute GitHub URLs. Set the intended public repository URL
once before publishing:

```sh
python3 scripts/configure_repository.py https://github.com/YOUR_NAME/YOUR_REPO
python3 scripts/validate_payload.py
```

The configuration command also prints the two `PayloadRepository.kt` constants
to use in the app. The app endpoint change consists only of:

```kotlin
private const val COMMIT_API_URL =
    "https://api.github.com/repos/YOUR_NAME/YOUR_REPO/git/ref/heads/main"
private const val RAW_REPOSITORY =
    "https://raw.githubusercontent.com/YOUR_NAME/YOUR_REPO"
```

Publish this Git repository with `main` as its default branch. No generated
`build/` directory, device logs, or firmware images should be uploaded.

## Build the exploit

Use an Android NDK with the Linux `aarch64-linux-android35-clang` toolchain:

```sh
make TARGET=r9q-G990B2XXSJIZF1 ANDROID_NDK_HOME=/path/to/android-ndk
```

Outputs are written to `build/r9q-G990B2XXSJIZF1/`. The shipped app payload is
`artifacts/r9q-G990B2XXSJIZF1/cve-2026-43499-app.so`; the app downloads the
matching KernelSU late-loader from `kernelsu/ksud-r9q-G990B2XXSJIZF1`.

See [`kernelsu/README.md`](kernelsu/README.md) for the exact module and `ksud`
rebuild/audit procedure.

## Validation status

The underlying r9q exploit was previously device-tested. The KernelSU module and
`ksud` pair passed exact-target build, ELF, import, relocation, embedded-asset,
and hash validation. **KernelSU late-load hardware testing is still pending.**
Static checks do not establish SELinux, seccomp, mount, KDP, or late-load runtime
correctness.

The exploit source is based on the published CVE-2026-43499 work at
<https://github.com/NebuSec/CyberMeowfia/tree/main/IonStack/CVE-2026-43499/exploit>.
KernelSU changes are supplied as a patch against upstream v3.2.5.

Use only on devices you own or are explicitly authorized to test. No firmware
modification or bootloader unlock is part of this payload.
