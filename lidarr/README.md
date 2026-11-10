# Lidarr Helm Chart

Helm chart for [Lidarr](https://lidarr.audio) - Music collection manager.

## Database Modes

| Mode | Description |
|------|-------------|
| `sqlite` | Default. Local SQLite |
| `postgresExternal` | Existing PostgreSQL |
| `cnpgExisting` | Existing CloudNativePG cluster |
| `postgresBitnami` | Bitnami PostgreSQL subchart |

## Installation

```bash
helm install lidarr oci://ghcr.io/gpdl49/charts/lidarr
```

## Configuration

`config.xml` is owned by the app and stays writable. The `config.*` values below
are passed as `LIDARR__SECTION__KEY` env vars, which the app reads ahead of the file,
so they are enforced on every start. `config.apiKey` (or `config.apiKeySecret`)
is required: without it the app would generate a new key.

| Parameter | Default |
|-----------|---------|
| `config.apiKeySecret.name` / `.key` | `""` (Secret holding the API key; overrides `config.apiKey`) |
| `config.port` | `8686` |
| `config.instanceName` | `Lidarr` |
| `waitForPostgres.image` | `postgres:16.15-alpine@sha256:…` (init container that waits for Postgres) |

Templates come from the [servarr-common](../servarr-common/) library chart.
