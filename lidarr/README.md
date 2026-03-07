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
helm install lidarr oci://ghcr.io/vidurb/charts/lidarr
```

## Configuration

| Parameter | Default |
|-----------|---------|
| `config.port` | `8686` |
| `config.instanceName` | `Lidarr` |
