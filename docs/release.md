# Release runbook

## How a release happens

1. A pull request changes `version:` in `pubspec.yaml` **and**
   `verifierVersion` in `lib/src/version.dart` (a test keeps them equal) and
   adds a line to `CHANGELOG.md`.
2. CI on the pull request runs format, analyze and tests, and builds the
   binaries for every platform (they are not published).
3. When the pull request is merged, CI runs again on `main`. The release job
   reads the version, and if the tag `v<version>` does **not** exist yet it
   creates the GitHub Release `v<version>` at that commit, with:
   - `smara-verify-v<version>-macos-arm64.tar.gz`
   - `smara-verify-v<version>-macos-x64.tar.gz`
   - `smara-verify-v<version>-linux-x64.tar.gz`
   - `smara-verify-v<version>-linux-arm64.tar.gz`
   - `smara-verify-v<version>-windows-x64.zip`
   - `SHA256SUMS`
   - release notes generated from the merged pull requests.
4. If the tag exists already, the job says so and publishes nothing. A merge
   without a version bump (documentation, tests) therefore makes no release.

Version rule (semantic versioning): patch for fixes and wording, minor for a
new input or option, major for a change of exit codes or output that breaks
scripts. A new export `formatVersion` the tool learns to read is a minor
bump.

The first release is `v0.1.0`, made by the merge of the pull request that
introduces the tool.

## What could not be tested before the first real run

The workflow file is checked with `actionlint`, and the build and smoke test
were run by hand on macOS arm64. Only the first run on GitHub shows: the
hosted runners for the other four targets, packaging on Windows, the
artifact hand-over, and `gh release create`. If that run fails, fix it in a
pull request; nothing is published until the release job succeeds.

## Roll back or withdraw a release

- **Bad binaries, good code:** delete the release and its tag
  (`gh release delete v0.1.1 --cleanup-tag`), fix, bump the patch version
  and merge again. Never re-use a version number for different binaries:
  people may have recorded the checksums.
- **A wrong result (a real defect):** mark the release as such
  (`gh release edit v0.1.1 --prerelease --notes "Withdrawn: ..."`), publish
  a fixed version, and open an issue describing who is affected.
- `dart pub global activate --source git` users get the newest `main`;
  tell them to pass `--git-ref v0.1.0` to pin a version.

## Branch protection for `main` (recommended settings)

Settings, Branches (or Rules), for `main`:

- Require a pull request before merging, with at least one approval.
- Require status checks to pass: `Format, analyze, and test`, and the five
  `Build ...` checks; require branches to be up to date.
- Block force pushes and deletion.
- Do not allow bypassing the settings (include administrators).
- Settings, Actions, General: "Read repository contents" as the default
  workflow permission; do not allow Actions to create or approve pull
  requests.
- Settings, Tags: protect `v*` tags so only the release job (and
  administrators) can create them.

## Add code signing later

Needs the owner's accounts; keys go only into GitHub encrypted secrets (or
an environment with required reviewers), never into the repository or a
chat.

- **macOS:** an Apple Developer ID Application certificate and an App Store
  Connect API key; sign with `codesign --options runtime`, notarise with
  `xcrun notarytool submit --wait`, then staple. Run only in the release job.
- **Windows:** an Authenticode certificate (or Azure Trusted Signing); sign
  `smara-verify.exe` with `signtool` before packaging.
- Optionally add build provenance (`actions/attest-build-provenance`) so
  `gh attestation verify` can prove which workflow built a file.

Each is its own pull request with a new ADR superseding ADR 0008.
