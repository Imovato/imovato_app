# Imovato

Flutter application for property discovery, reservations, and booking flows.

## Architecture

- [Architecture roadmap](ARCHITECTURE_ROADMAP.md)
- [Architecture overview](docs/architecture/OVERVIEW.md)
- [Architecture decisions](docs/architecture/decisions/)
- [Riverpod migration tracker](RIVERPOD_MIGRATION.md)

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
  --dart-define=IMOVATO_API_BASE_URL=https://api.example.com/cadastral \
  --dart-define=IMOVATO_TRANSACTION_BASE_URL=https://api.example.com/transacional \
  --dart-define=IMOVATO_ENVIRONMENT=development
```

Use `--dart-define=IMOVATO_DEMO=true` for the local demo flow. Release builds
should provide both API URLs explicitly and keep demo mode disabled.
