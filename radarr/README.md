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
helm install radarr oci://ghcr.io/vidurb/charts/radarr

# With Bitnami PostgreSQL
helm install radarr oci://ghcr.io/vidurb/charts/radarr \
  --set database.mode=postgresBitnami \
  --set database.postgresBitnami.enabled=true \
  --set database.postgresBitnami.auth.password=your-password
```

## Configuration

| Parameter | Default |
|-----------|---------|
| `config.port` | `7878` |
| `config.instanceName` | `Radarr` |
