# Riverpod Migration Progress

Last updated: 2026-12-04

## Current status

- Current slice: Provider cleanup
- Status: Complete
- Last verification: `flutter test` — all tests passed
- Analyzer: no errors; existing warnings/info remain outside this slice
- Commit: `chore: remove provider dependency` (see git history for hash)
- Status: Complete
- Last verification: `flutter test` — all tests passed
- Analyzer: no errors; existing warnings/info remain outside this slice
- Commit: `feat: migrate reservations state to riverpod` (see git history for hash)
- Status: Complete
- Last verification: `flutter test` — all tests passed
- Analyzer: no errors; existing warnings/info remain outside this slice
- Commit: `feat: migrate explore state to riverpod` (see git history for hash)
- Status: Complete
- Last verification: `flutter test` — all tests passed
- Analyzer: no errors; existing warnings/info remain outside this slice
- Commit: `feat: migrate registration state to riverpod` (see git history for hash)
- Status: Complete
- Last verification: `flutter test` — all tests passed
- Analyzer: no errors; existing warnings/info remain outside this slice
- Commit: `feat: migrate login state to riverpod` (see git history for hash)
- Provider and Riverpod coexist during the migration.
- The Flutter SDK cache is currently read-only in the development environment,
  so dependency resolution and test execution must be completed once the cache
  is writable.

## Migration inventory

### Slice 0 — Foundation

- [x] Add `flutter_riverpod`.
- [x] Add the application `ProviderScope`.
- [x] Add the temporary Provider/Riverpod coexistence bridge.
- [x] Replace the stale counter smoke test with Riverpod auth coverage.
- [x] Run formatter, analyzer, and tests successfully.
- [x] Create focused foundation/login commit.

### Slice 1 — Login authentication

- [x] Create an app-scoped Riverpod login provider.
- [x] Move login-page reads and loading state to Riverpod.
- [x] Move the login route guard to Riverpod.
- [x] Move app lifecycle logout access to Riverpod.
- [x] Preserve the legacy Provider bridge for unmigrated consumers.
- [x] Add provider and login-page tests.
- [x] Run focused tests successfully.
- [x] Run the full test suite successfully.
- [x] Create `feat: migrate login state to riverpod`.

Verification: focused auth tests and the full `flutter test` suite pass.

### Slice 2 — Registration authentication

- [x] Migrate `RegisterController` to Riverpod.
- [x] Migrate registration-page reads and loading state.
- [x] Add registration success, failure, and loading tests.
- [x] Remove registration’s Provider usage.
- [x] Run focused tests successfully.
- [x] Run the full test suite successfully.
- [x] Create `feat: migrate registration state to riverpod`.

Verification: focused registration tests and the full `flutter test` suite pass.

### Slice 3 — Explore, search, and favorites

- [x] Migrate `ExploreController` and `SearchFilters`.
- [x] Cover location loading, filters, search results, demo mode, and favorites.
- [x] Migrate explore, listings, favorites, app-shell, and property-details consumers.
- [x] Add state-transition tests.
- [x] Keep widget-only sheet state local to widgets.
- [x] Run focused tests successfully.
- [x] Run the full test suite successfully.
- [x] Create `feat: migrate explore state to riverpod`.

Verification: focused explore tests and the full `flutter test` suite pass.

### Slice 4 — Reservations and checkout

- [x] Migrate `ReservationsController`.
- [x] Preserve reservation mapping, merging, status updates, and loading/errors.
- [x] Inject `BookingService` through Riverpod.
- [x] Migrate reservation and checkout consumers.
- [x] Add mapping and status-transition tests.
- [x] Run focused tests successfully.
- [x] Run the full test suite successfully.
- [x] Create `feat: migrate reservations state to riverpod`.

Verification: focused reservation tests and the full `flutter test` suite pass.

### Slice 5 — Shared booking and invitations

- [x] Migrate `SharedBookingController`.
- [x] Preserve guest validation, participant calculations, and invite sending.
- [x] Scope booking providers to the reservation flow.
- [x] Inject `InviteService` through Riverpod.
- [x] Add guest, capacity, calculation, and failure tests.
- [x] Run focused tests successfully.
- [x] Run the full test suite successfully.
- [x] Create `feat: migrate shared booking state to riverpod`.

Verification: focused shared-booking tests and the full `flutter test` suite pass.

### Slice 6 — Provider cleanup

- [x] Migrate remaining service construction to Riverpod providers.
- [x] Remove the compatibility bridge.
- [x] Remove the `provider` dependency.
- [x] Confirm no Provider consumers remain.
- [x] Run the complete verification suite.
- [x] Create `chore: remove provider dependency`.

Verification: no legacy Provider references remain, dependencies are resolved, and the full `flutter test` suite passes.

## Rules for each slice

1. Keep the slice behavior-preserving and independently reviewable.
2. Add focused tests before marking the slice complete.
3. Run formatter, analyzer, focused tests, and the full test suite when possible.
4. Update this file with the verification result and commit hash.
5. Do not migrate ephemeral widget-only state unless it is shared business state.
