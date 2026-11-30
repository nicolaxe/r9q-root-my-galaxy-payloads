#!/usr/bin/env python3
"""Offline integrity checks for the shipped single-target payload repository."""

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TARGET = "r9q-G990B2XXSJIZF1"
EXPECTED = {
    f"artifacts/{TARGET}/cve-2026-43499-app.so": (
        133936,
        "fe23abc10a1b68ada04ad473f8e819bd18c965bb07b59b4d410381fd28db33d5",
    ),
    f"kernelsu/{TARGET}_kernelsu.ko": (
        311432,
        "769e178b36ab2cd0d469a1bca8ad418443bbb006ac8ea7220584d1c023ee4080",
    ),
    f"kernelsu/ksud-{TARGET}": (
        4864536,
        "ffcdc6e120f43e16ca094c4415dee5c1056ebd4db45e7959039ef64b29b1f273",
    ),
}

for relative, (expected_size, expected_hash) in EXPECTED.items():
    raw = (ROOT / relative).read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    assert len(raw) == expected_size, (relative, len(raw), expected_size)
    assert digest == expected_hash, (relative, digest, expected_hash)
    assert raw[:4] == b"\x7fELF", relative
    print(f"OK {relative}: {len(raw)} bytes, SHA-256 {digest}")

manifest = json.loads((ROOT / "support" / "targets-v3.json").read_text(encoding="utf-8"))
assert manifest["schemaVersion"] == 3
assert len(manifest["payloads"]) == 1
profile = manifest["payloads"][0]
assert profile["payloadId"] == TARGET
assert profile["models"] == ["SM-G990B2"]
assert profile["kernelVersions"] == ["5.4.289"]
for kind, relative in (
    ("exploit", f"artifacts/{TARGET}/cve-2026-43499-app.so"),
    ("kernelsu", f"kernelsu/ksud-{TARGET}"),
):
    artifact = profile[kind]
    assert artifact["size"] == EXPECTED[relative][0]
    assert artifact["url"].endswith("/main/" + relative), artifact["url"]

urls = [profile[kind]["url"] for kind in ("exploit", "kernelsu")]
if any("GITHUB_OWNER/GITHUB_REPOSITORY" in url for url in urls):
    print("Manifest hashes and sizes passed; run configure_repository.py before publishing.")
else:
    prefixes = {url.split("/main/", 1)[0] for url in urls}
    assert len(prefixes) == 1
    assert "BuSung-dev" not in prefixes.pop()
    print("Manifest, configured repository URLs, hashes, and sizes passed.")
