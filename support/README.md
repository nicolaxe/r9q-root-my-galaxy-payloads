# Support feed schema

`targets-v3.json` contains only the exact `r9q-G990B2XXSJIZF1` target.
Automatic selection requires both an exact `Build.MODEL` match for `SM-G990B2`
and the three-part kernel version `5.4.289` from `uname -r`.

Each artifact contains only its absolute raw GitHub `url` and byte `size`, as
required by Root My Galaxy schema version 3. Kernel suffixes, build fingerprints,
and security-patch dates do not participate in manifest matching; the native
payload separately enforces the exact firmware fingerprint and kernel release.

Before publishing, replace the placeholder owner/repository in both URLs:

```sh
python3 scripts/configure_repository.py https://github.com/YOUR_NAME/YOUR_REPO
```

The app resolves the current `main` commit, fetches this manifest at that commit,
and rewrites each artifact URL from `main` to the same immutable commit.
