# Whisparr Helm Chart

Helm chart for [Whisparr](https://whisparr.com) - Adult media manager.

## Database Modes

| Mode | Description |
|------|-------------|
| `sqlite` | Default. Local SQLite |
| `postgresExternal` | Existing PostgreSQL |
| `cnpgExisting` | Existing CloudNativePG cluster |
| `postgresBitnami` | Bitnami PostgreSQL subchart |

## Installation

```bash
helm install whisparr oci://ghcr.io/vidurb/charts/whisparr
```

## Configuration

| Parameter | Default |
|-----------|---------|
| `config.port` | `6969` |
| `config.branch` | `nightly` |
| `config.whisparrMetadata` | `https://api.whisparr.com/v3/{route}` |
