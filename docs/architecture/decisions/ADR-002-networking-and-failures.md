# ADR-002: Centralize configuration, networking, and failures

- Status: Accepted
- Date: 2026-12-04

## Context

Backend configuration and HTTP behavior are not yet represented by a single
typed boundary. Direct calls and untyped errors make tests and environment
changes harder.

## Decision

Use typed runtime configuration, an injectable `http.Client`, and one small API
client boundary in `core`. Repositories translate transport and serialization
errors into typed application/domain failures. Keep `package:http`; do not add a
second HTTP stack during this refactor.

## Consequences

Network behavior becomes testable without real requests, environment settings are
visible at bootstrap, and presentation code no longer needs to interpret HTTP
status codes. The initial client may remain deliberately small and grow with
feature needs.

