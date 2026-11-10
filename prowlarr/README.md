# Prowlarr Helm Chart

Helm chart for [Prowlarr](https://prowlarr.com) - Indexer manager for the Arr stack.

## Database Modes

| Mode | Description |
|------|-------------|
| `sqlite` | Default. Local SQLite |
| `postgresExternal` | Existing PostgreSQL |
| `cnpgExisting` | Existing CloudNativePG cluster |
| `postgresBitnami` | Bitnami PostgreSQL subchart |

Note: Prowlarr does not require a media mount (config-only storage).

## Installation

```bash
helm install prowlarr oci://ghcr.io/gpdl49/charts/prowlarr
```

## Configuration

`config.xml` is owned by the app and stays writable. The `config.*` values below
are passed as `PROWLARR__SECTION__KEY` env vars, which the app reads ahead of the file,
so they are enforced on every start. `config.apiKey` (or `config.apiKeySecret`)
is required: without it the app would generate a new key.

| Parameter | Default |
|-----------|---------|
| `config.apiKeySecret.name` / `.key` | `""` (Secret holding the API key; overrides `config.apiKey`) |
| `config.port` | `9696` |
| `config.instanceName` | `Prowlarr` |
| `waitForPostgres.image` | `postgres:16.15-alpine@sha256:…` (init container that waits for Postgres) |

Templates come from the [servarr-common](../servarr-common/) library chart.
