# ADR 0005: No network, no telemetry, no writing

Status: accepted (2026-12-03). Owner may overrule; see docs/decisions.md.

## Decision

The tool opens no network connection, sends no telemetry and writes no files.

## Context

Books are confidential. An auditor must be able to run the tool on an offline machine and trust that the file goes nowhere. Fewer capabilities also mean less to review.

## Consequences

No update check: people get new versions from the Releases page. A test proves the rule on every change (source scan, dependency allow-list, run with networking switched off). Adding any networking needs a new ADR and owner approval.
