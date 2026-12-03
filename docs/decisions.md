# Decision log

Owner decisions that shaped this repository, with dates. "By default" means
the recommended option was taken because no answer was given; the owner may
overrule any of them (open an issue or a pull request that changes the ADR).

| Date | Decision | How | Record |
|------|----------|-----|--------|
| 2026-12-03 | Build the verifier as a separate public repository under the MIT licence | owner | ADR 0004 |
| 2026-12-03 | What it must prove: entries not changed after the fact (hash chain and signatures), exported bills match the signed manifest, which key signed; and say what it does not prove (completeness, truth, who owns a key) | by default | README section 1 |
| 2026-12-03 | Dart command-line program, re-implementing the app's own check; console report plus `--json` | by default | ADR 0001 |
| 2026-12-03 | Input: a new verifiable export file from the app (ledger chain export, JSON, versioned) and the existing accountant export ZIP; not the CSV "Verified" column, not the encrypted backup | by default | ADR 0002 |
| 2026-12-03 | Platforms: macOS, Windows and Linux binaries plus `dart pub global activate`; `SHA256SUMS` with each release | by default | ADR 0006, 0007 |
| 2026-12-03 | Binaries in GitHub Releases; a merge to `main` triggers a release automatically, versioned from `pubspec.yaml` (release only when the tag is new); first version v0.1.0 | owner | ADR 0006, docs/release.md |
| 2026-12-03 | Security contact for `SECURITY.md` is `security@smaraaccount.com` (report privately by email; no public issue; no bounty) | owner | SECURITY.md |
| 2026-12-03 | Harden CI: actions pinned to SHAs, least privilege, no secrets, no `pull_request_target`, release only from `main` | owner | ADR 0006 |
| 2026-12-03 | Binaries unsigned at first; signing later with the owner's accounts | owner (caveat) | ADR 0008 |
| 2026-12-03 | Repository fully independent of the app repository (own conventions, specs, docs) | owner | AGENTS.md, docs/handover.md |
| 2026-12-03 | The app's "Export for independent check" is offered on all plans (plan placement is the owner's to confirm) | by default | README section 2 |

## Open

- Plan placement of the export in the app (all plans, or a paid plan).
- German, French, Italian and Spanish versions of the README.
- Whether the app should show the key fingerprint so owners can give it to
  their accountant.
- Code signing and notarisation (needs the owner's accounts).
