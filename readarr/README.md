# Readarr Helm Chart

Helm chart for [Readarr](https://readarr.com) - E-book and audiobook manager.

## Database Modes

| Mode | Description |
|------|-------------|
| `sqlite` | Default. Local SQLite |
| `postgresExternal` | Existing PostgreSQL (supports cache DB) |
| `cnpgExisting` | Existing CloudNativePG cluster |
| `postgresBitnami` | Bitnami PostgreSQL subchart |

Readarr uses three databases when using PostgreSQL: main, log, and cache.

## Installation

```bash
helm install readarr oci://ghcr.io/vidurb/charts/readarr
```

## Configuration

| Parameter | Default |
|-----------|---------|
| `config.port` | `8787` |
| `config.branch` | `develop` |
| `env.metadataUrl` | `https://api.bookinfo.pro` |
