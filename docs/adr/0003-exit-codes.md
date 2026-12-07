# ADR 0003: Exit codes 0, 1, 2

Status: accepted (2026-12-03). Owner may overrule; see docs/decisions.md.

## Decision

Exit code 0 when every check passed, 1 when at least one check failed, 2 when the file could not be read or the command was wrong (nothing was checked).

## Context

Scripts and audit pipelines need to tell "tampered" from "could not check" without parsing text.

## Consequences

`--json` carries the same code in `exitCode`. Code 2 never means "tampered"; the report says to ask for a new export.
