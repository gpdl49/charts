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

| Parameter | Default |
|-----------|---------|
| `config.port` | `9696` |
| `config.instanceName` | `Prowlarr` |
