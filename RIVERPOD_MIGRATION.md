# Riverpod Migration Progress

Last updated: 2026-12-04

## Current status

The migration from Provider to Riverpod is complete. Future architecture work
should follow [ARCHITECTURE_ROADMAP.md](ARCHITECTURE_ROADMAP.md).

- State management: Riverpod 2.6.1
- Legacy Provider dependency: removed
- Migration status: complete
- Verification: the full Flutter test suite passed after the final migration
  slices

## Completed slices

### Foundation and login

- [x] Add `flutter_riverpod` and the application `ProviderScope`.
- [x] Replace the stale counter smoke test with Riverpod auth coverage.
- [x] Migrate login state, loading, route guarding, and lifecycle logout access.
- [x] Preserve compatibility while unmigrated consumers were being moved.
- [x] Add focused auth and login-page tests.

Commit subjects:

- `feat: migrate login state to riverpod`
- `chore: remove provider dependency`

### Registration

- [x] Migrate `RegisterController` and registration-page state.
- [x] Cover success, failure, and loading states.
- [x] Remove registration's Provider usage.

Commit subject: `feat: migrate registration state to riverpod`

### Explore, search, and favorites

- [x] Migrate `ExploreController` and `SearchFilters`.
- [x] Cover location loading, filters, search results, demo mode, and favorites.
- [x] Migrate explore, listings, favorites, app shell, and property details.
- [x] Keep widget-only sheet state local to widgets.
- [x] Add state-transition tests.

Commit subject: `feat: migrate explore state to riverpod`

### Reservations and checkout

- [x] Migrate `ReservationsController` and its consumers.
- [x] Preserve reservation mapping, merging, status updates, loading, and errors.
- [x] Inject `BookingService` through Riverpod.
- [x] Add mapping and status-transition tests.
- [x] Migrate shared booking state and invitation flows.

Commit subjects:

- `feat: migrate reservations state to riverpod`
- `feat: migrate shared booking state to riverpod`

## Follow-up architecture work

Riverpod is now the composition mechanism, but some providers still compose
legacy services directly. The next work is tracked in the architecture roadmap:

1. Centralize configuration, HTTP, failures, and logging.
2. Introduce feature repository boundaries and DTO mapping.
3. Simplify application workflows and presentation composition.
4. Establish permanent quality gates and remove migration leftovers.

## Verification commands

```bash
dart format .
flutter analyze
flutter test
```
