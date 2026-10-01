# Readarr Helm Chart

> **Unused.** No HelmRelease consumes this chart; Readarr runs as a plain StatefulSet in `clusters/centerpoint/media-system/readarr/`.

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
helm install readarr oci://ghcr.io/gpdl49/charts/readarr
```

## Configuration

| Parameter | Default |
|-----------|---------|
| `config.port` | `8787` |
| `config.branch` | `develop` |
| `env.metadataUrl` | `https://api.bookinfo.pro` |
