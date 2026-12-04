# Architecture Improvement Roadmap

Last updated: 2026-12-04

This document is the execution tracker for the app architecture improvement. Each
slice should remain small enough to review, test, and commit independently.

## Current status

- Current slice: Architecture Slice 7 — quality gates and cleanup
- Status: Complete
- Riverpod migration: complete; see [RIVERPOD_MIGRATION.md](RIVERPOD_MIGRATION.md)

## Baseline findings

- Riverpod is the application state-management solution and the legacy Provider
  dependency has been removed.
- Feature folders already exist, but responsibilities are mixed between pages,
  controllers, services, and models.
- Authentication, booking, and explore code still access infrastructure directly.
- HTTP configuration and error handling are not centralized.
- Explore/search contain duplicated property models and placeholder data-layer
  files that do not yet define useful boundaries.
- Tests cover the migrated Riverpod state, but there are no explicit repository,
  mapping, or application-flow contracts.

## Architecture principles

- Organize by feature first; keep each feature's domain, data, application, and
  presentation responsibilities close together.
- Keep domain models and business rules independent from Flutter and JSON.
- Keep external systems behind typed clients, repositories, and adapters.
- Compose dependencies in Riverpod providers rather than constructing them in
  widgets or controllers.
- Prefer small, reversible changes with focused tests and commits.
- Keep implementation and documentation in English; preserve Portuguese product
  copy shown to users.

## Migration slices

### Slice 0 — Documentation baseline

- [x] Document the target architecture and dependency rules.
- [x] Record the main architectural decisions as ADRs.
- [x] Create this roadmap and link it from the project documentation.
- [x] Remove obsolete architecture TODOs from `main.dart`.
- [x] Normalize the Riverpod migration tracker.
- [x] Run formatter and the full test suite.
- [x] Verify the touched Dart entrypoint with the analyzer.
- [x] Record the project-wide analyzer baseline: 211 existing info-level issues
  remain outside this documentation slice and are tracked for Slice 7.
- [x] Create a focused documentation commit.

### Slice 1 — Configuration and infrastructure foundation

- [x] Add typed runtime configuration with safe defaults.
- [x] Introduce an injectable `http.Client` and one API client boundary.
- [x] Add typed API failures and a logging abstraction.
- [x] Move infrastructure primitives into `lib/core` without changing feature
  behavior.
- [x] Add unit tests for configuration, API errors, client behavior, and provider
  composition.

Verification: focused infrastructure tests and the full `flutter test` suite pass;
new infrastructure files and `lib/main.dart` analyze cleanly.

### Slice 2 — Authentication and session boundary

- [x] Define an authentication repository and session contract.
- [x] Move login/registration transport and auth storage behind data-layer
  implementations.
- [x] Expose authentication dependencies through one Riverpod composition root.
- [x] Preserve login, registration, logout, and route-guard behavior.
- [x] Add repository, persistence, provider, and session-flow tests.

Verification: focused authentication tests and the full `flutter test` suite pass;
the auth feature scope analyzes cleanly. Legacy storage consumers outside auth
remain until their owning feature slices are migrated.

### Slice 3 — Explore and search data boundary

- [x] Consolidate the property model and remove duplicate representations.
- [x] Define property DTOs and mappers at the data boundary.
- [x] Introduce repositories for locations, properties, and favorites.
- [x] Keep demo data as an explicit data source rather than a controller concern.
- [x] Add mapping, repository, query, fallback, and state-transition tests.

Verification: focused repository/explore tests and the full `flutter test` suite
pass. The new explore/search data and application files analyze cleanly; twelve
existing presentation deprecation infos remain for the presentation/quality
slices.

### Slice 4 — Checkout and reservation data boundary

- [x] Define booking, reservation, and invitation repository contracts.
- [x] Move HTTP, authentication headers, JSON decoding, and reservation mapping
  out of controllers and services.
- [x] Preserve existing loading, empty, success, and failure behavior for
  reservation status and invitation flows.
- [x] Add repository, DTO mapping, authorization, fallback, and state-transition
  tests.

Verification: focused checkout tests and the full `flutter test` suite pass (28
tests). New checkout boundary files analyze cleanly; 24 existing checkout
presentation/controller infos remain for the presentation and quality slices.

### Slice 5 — Application/use-case organization

- [x] Add focused checkout and invitation application actions for booking,
  payment, cancellation, check-in, guest counts, and invitations.
- [x] Keep orchestration in application providers and repository contracts.
- [x] Remove direct `InviteService` construction from pending-invites
  presentation code and use Riverpod-composed actions.
- [x] Add action tests for the highest-value booking and invitation workflows.

Verification: focused checkout action/state tests and the full `flutter test`
suite pass (30 tests). New action files and the pending-invites consumer analyze
cleanly; existing checkout UI logging/style infos remain for later quality work.

### Slice 6 — Presentation composition and UX quality

- [x] Keep the pending-invites page composed from Riverpod application actions.
- [x] Replace deprecated radio-group wiring with Flutter's `RadioGroup` API.
- [x] Audit the location/filter sheets for bounded scrolling and parent-data-safe
  layout composition.
- [x] Add a widget test for selecting and applying a location without scrolling.

Verification: explore presentation analysis is clean and the full `flutter test`
suite passes (31 tests). No ParentData or layout exceptions were introduced.

### Slice 7 — Quality gates and cleanup

- [x] Establish CI checks for format, analyzer, tests, and architecture
  dependencies.
- [x] Remove obsolete compatibility code and empty placeholders.
- [x] Add lightweight architecture checks for forbidden dependencies.
- [x] Document local development, demo mode, and release configuration.

Verification: `bash tool/verify.sh` passes; it reports existing info-level
analyzer findings without failing the gate, while errors and warnings remain
fatal. The full suite passes 31 tests.

## Definition of done for every slice

- The slice has a clear scope and does not mix unrelated refactors.
- Existing behavior is preserved unless the slice explicitly changes it.
- Focused tests and the full test suite pass.
- `dart format` and `flutter analyze` are clean for touched code.
- The roadmap is updated and the result is committed with a focused message.

