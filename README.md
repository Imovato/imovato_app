# Imovato

Flutter application for property discovery, reservations, and booking flows.

## Architecture

- [Architecture overview](docs/architecture/OVERVIEW.md)
- [Architecture decisions](docs/architecture/decisions/)

## Local verification

```bash
bash tool/verify.sh
```

The verification gate checks formatting, analyzer warnings/errors, architecture
dependencies, and the full test suite. Existing info-level analyzer findings are
reported but are not fatal until the quality-cleanup backlog removes them.

## Configuration

Runtime values are supplied with `--dart-define`:

```bash
flutter run \
  --dart-define=IMOVATO_API_BASE_URL=https://cadastral-imovato-35ca7e6548df.herokuapp.com/cadastral \
  --dart-define=IMOVATO_TRANSACTION_BASE_URL=https://transacional-imovato-9daff7c83047.herokuapp.com/transacional \
  --dart-define=IMOVATO_ENVIRONMENT=development
```

Use `--dart-define=IMOVATO_DEMO=true` for the local demo flow. Release builds
should provide both API URLs explicitly and keep demo mode disabled.
