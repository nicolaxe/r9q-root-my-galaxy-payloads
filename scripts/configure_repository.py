#!/usr/bin/env python3
"""Set the public GitHub repository used by the schema-v3 manifest."""

import argparse
import json
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "support" / "targets-v3.json"


def parse_repository(value: str) -> tuple[str, str]:
    parsed = urlparse(value)
    if parsed.scheme != "https" or parsed.netloc.lower() != "github.com":
        raise ValueError("Use an HTTPS github.com repository URL")
    parts = parsed.path.strip("/").split("/")
    if len(parts) != 2 or not all(parts):
        raise ValueError("Expected https://github.com/OWNER/REPOSITORY")
    owner, repository = parts
    if repository.endswith(".git"):
        repository = repository[:-4]
    if not repository or owner in {"GITHUB_OWNER", "YOUR_NAME"}:
        raise ValueError("Replace the placeholders with the real owner and repository")
    return owner, repository


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repository", help="https://github.com/OWNER/REPOSITORY")
    args = parser.parse_args()
    try:
        owner, repository = parse_repository(args.repository)
    except ValueError as error:
        parser.error(str(error))

    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    prefix = f"https://raw.githubusercontent.com/{owner}/{repository}/main/"
    for payload in manifest["payloads"]:
        for kind in ("exploit", "kernelsu"):
            url = payload[kind]["url"]
            if "/main/" not in url:
                raise ValueError(f"Cannot extract artifact path from {url}")
            relative = url.split("/main/", 1)[1]
            payload[kind]["url"] = prefix + relative
    MANIFEST.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    print(f"Configured {MANIFEST}")
    print("Use these values in PayloadRepository.kt:")
    print(f'COMMIT_API_URL = "https://api.github.com/repos/{owner}/{repository}/git/ref/heads/main"')
    print(f'RAW_REPOSITORY = "https://raw.githubusercontent.com/{owner}/{repository}"')


if __name__ == "__main__":
    main()
