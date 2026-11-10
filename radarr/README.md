# Radarr Helm Chart

Helm chart for [Radarr](https://radarr.video) - Movie collection manager.

## Database Modes

| Mode | Description |
|------|-------------|
| `sqlite` | Default. Local SQLite in `/config` |
| `postgresExternal` | Existing PostgreSQL |
| `cnpgExisting` | Existing CloudNativePG cluster |
| `postgresBitnami` | Bitnami PostgreSQL subchart |

## Installation

```bash
# SQLite (default)
helm install radarr oci://ghcr.io/gpdl49/charts/radarr

# With Bitnami PostgreSQL
helm install radarr oci://ghcr.io/gpdl49/charts/radarr \
  --set database.mode=postgresBitnami \
  --set database.postgresBitnami.enabled=true \
  --set database.postgresBitnami.auth.password=your-password
```

## Configuration

`config.xml` is owned by the app and stays writable. The `config.*` values below
are passed as `RADARR__SECTION__KEY` env vars, which the app reads ahead of the file,
so they are enforced on every start. `config.apiKey` (or `config.apiKeySecret`)
is required: without it the app would generate a new key.

| Parameter | Default |
|-----------|---------|
| `config.apiKeySecret.name` / `.key` | `""` (Secret holding the API key; overrides `config.apiKey`) |
| `config.port` | `7878` |
| `config.instanceName` | `Radarr` |
| `waitForPostgres.image` | `postgres:16.15-alpine@sha256:…` (init container that waits for Postgres) |

Templates come from the [servarr-common](../servarr-common/) library chart.
