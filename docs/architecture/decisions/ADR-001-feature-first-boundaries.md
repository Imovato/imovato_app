# ADR-001: Use feature-first boundaries

- Status: Accepted
- Date: 2026-12-04

## Context

The app has feature folders, but infrastructure and workflow responsibilities are
currently mixed across pages, controllers, and shared services. A broad layered
rewrite would create a large, risky change.

## Decision

Keep features as the primary ownership boundary. Within each feature, introduce
`domain`, `data`, `application`, and `presentation` responsibilities as needed.
Use `core` for cross-cutting infrastructure and keep `shared` limited to truly
reusable UI/value helpers.

## Consequences

Feature changes remain discoverable and can be migrated independently. Some
temporary duplication is acceptable during migration, but new cross-feature
behavior must not be placed in an unowned shared service.

