# Security policy

## Reporting a vulnerability

Please do not open a public issue for a security problem (for example, a
tampered export the tool wrongly reports as passed, or a file that makes
the tool misbehave).

Report it privately through GitHub: on this repository, open **Security**,
then **Report a vulnerability** (private vulnerability reporting).

Contact: `[OPEN: security contact address, to be set by the owner]`

Please include the tool version (`smara-verify --version`), your system, and,
if you can, a file that shows the problem (with made-up data).

We aim to acknowledge a report within 5 working days.

## Scope

- In scope: wrong verdicts (a tampered file that passes, a valid file that
  fails), crashes or excessive resource use on crafted input, anything that
  makes the tool access the network or write files, and the release process
  (workflows, binaries, checksums).
- Out of scope: the Smara Account app itself (report through the app's
  support channel).

## Supported versions

The latest release. Fixes are released as a new version; see
docs/release.md.
