# ADR-004: Keep domain models independent from transport models

- Status: Accepted
- Date: 2026-12-04

## Context

Explore/search currently contain overlapping property representations, while data
layer placeholders do not yet protect the rest of the app from backend changes.

## Decision

Domain entities and repository contracts are plain Dart. DTOs, JSON conversion,
demo data, and remote/storage implementations belong to `data`. Mappers convert
between DTOs and domain entities. Repositories are introduced at external system
boundaries, not for every in-memory helper.

## Consequences

Backend payload changes stay localized, domain tests do not require Flutter or
network fixtures, and the app can replace demo data with remote data without
changing presentation contracts.

