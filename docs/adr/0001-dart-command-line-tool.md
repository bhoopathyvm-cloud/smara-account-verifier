# ADR 0001: Dart command-line tool

Status: accepted (2026-12-03). Owner may overrule; see docs/decisions.md.

## Decision

The tool is a command-line program written in Dart, compiled to one native binary per platform with `dart compile exe`.

## Context

The Smara Account app is written in Dart, so the check could be ported line by line and compared with the app's own verifier on shared test vectors. A command line is the smallest thing an auditor can run and script; it needs no installer and no GUI toolkit. Dart compiles to self-contained native binaries and can also be run from source with `dart pub global activate`.

## Consequences

A person must open a terminal. A small GUI may follow later as a separate change. The check logic is a port of the app's (the app's code is not published), kept identical by the golden vectors (ADR 0002).
