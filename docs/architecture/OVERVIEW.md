# Architecture Overview

## Goal

Imovato should be easy to change without coupling UI code to HTTP, storage, or
backend response formats. The target is a pragmatic feature-first architecture,
introduced incrementally without a large rewrite.

## Target structure

```text
lib/
  app/                         # bootstrap, routing, theme, app shell
  core/                        # cross-cutting infrastructure and primitives
    config/
    errors/
    network/
    logging/
  features/<feature>/
    application/               # Riverpod composition and user workflows
    data/                      # DTOs, mappers, API/storage adapters
    domain/                    # entities, value objects, repository contracts
    presentation/              # pages, widgets, feature-specific UI state
  shared/                      # reusable UI components and small value helpers
```

Existing folders may be migrated one boundary at a time. A folder move is not a
requirement unless it makes ownership clearer or removes a dependency violation.

## Dependency rules

- `presentation` may depend on `application` and `domain`; it must not import
  HTTP clients, storage packages, or JSON DTOs.
- `application` coordinates workflows through domain contracts and Riverpod
  providers; it must not contain widget layout code.
- `data` implements domain contracts and owns serialization, HTTP, storage, and
  demo data sources.
- `domain` is plain Dart. It must not import Flutter, Riverpod, HTTP, or storage.
- `core` provides infrastructure and cross-cutting primitives; it must not know
  about a concrete feature.
- `shared` is for genuinely reusable UI/value helpers, not a dumping ground for
  feature behavior.
- Providers are the composition root: dependencies are created and overridden
  there for tests.

## State ownership

- Use local widget state for transient presentation concerns such as a selected
  tab, an open sheet, or a text-field controller.
- Use Riverpod for state shared across widgets, asynchronous workflows, session
  state, and data that must survive widget rebuilds.
- Keep state transitions explicit and testable; do not mutate domain objects from
  widgets.

## Data flow

```text
Widget → application provider/action → domain contract
                              ↓
                    data repository → core client/storage → external system
```

External response shapes stop at the data layer. Mappers produce domain models,
and typed failures travel back through the application layer to presentation.

## Naming and language

Code, symbols, comments, documentation, and architecture decisions are written
in English. User-facing product copy can remain in its existing language. Names
should describe the role of a type (`AuthRepository`, `PropertyDto`,
`BookingFailure`) rather than the implementation detail (`Manager`, `Helper`).

## Testing strategy

- Domain and mapping tests are fast unit tests.
- Repository tests use injected clients/data sources and cover success and
  failure contracts.
- Provider tests cover state transitions and dependency overrides.
- Widget tests cover critical user journeys and layout constraints.
- The full suite, analyzer, and formatter are required before each focused
  architecture commit.

See the [architecture roadmap](../../ARCHITECTURE_ROADMAP.md) for the ordered
implementation slices and [ADRs](decisions/) for the decisions behind this
structure.

