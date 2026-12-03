## Why

Smara Account promises that an accountant, an auditor or an authority can
check the books without the app. The app signs and chains every entry, but
nobody outside the app could repeat that check: no export carried the chain,
and no tool existed.

## What Changes

- A command-line tool `smara-verify` that checks, offline, a ledger chain
  export (`*.smara-chain.json`, format 1) and an accountant export ZIP
  (`manifest.json`, `manifest.sig`, bills).
- A written specification of the input formats and the check algorithm,
  complete enough to re-implement the tool.
- Golden vectors from the app, with the app's verdicts, and tests that hold
  this tool to the same verdicts.
- CI that formats, analyzes, tests and builds for macOS, Windows and Linux,
  and publishes a GitHub Release when a new version reaches `main`.
- A README for an accountant or auditor, and the repository's own working
  conventions, decisions and handover.

## Impact

New repository content only. The first release (v0.1.0) is published by
CI when this change is merged.
