# ADR-003: Use Riverpod as the composition root

- Status: Accepted
- Date: 2026-12-04

## Context

The app has completed its incremental migration from Provider to Riverpod. The
next risk is recreating dependencies directly in widgets or feature controllers.

## Decision

Use manual Riverpod providers for dependency composition and state ownership. Keep
providers close to the feature they compose, override them in tests, and defer
code generation until the project has a clear need for it. New code must not
introduce another state-management mechanism.

## Consequences

Dependencies are explicit and testable, while the codebase avoids a generator
migration and its build complexity. Existing controllers can be retired
incrementally rather than rewritten solely for structural consistency.

