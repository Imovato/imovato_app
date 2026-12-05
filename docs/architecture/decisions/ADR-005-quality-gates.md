# ADR-005: Treat verification as part of each architecture slice

- Status: Accepted
- Date: 2026-12-04

## Context

Incremental refactoring is only safe when each slice can be reviewed and
validated independently. The app has already benefited from focused Riverpod
tests and commits.

## Decision

Every slice must include focused tests, the full test suite, formatting, and
analysis for touched code. Architecture documentation is updated with the result
and each slice receives one focused commit. Production code should use an
injectable logging abstraction instead of ad hoc `print` calls.

## Consequences

Progress is auditable and regressions are easier to localize. Some slices will
take longer because their tests expose pre-existing coupling; that coupling is
treated as useful migration feedback rather than hidden by broad rewrites.

