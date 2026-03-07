# Servarr Helm Charts

Standalone Helm charts for the Servarr media stack, publishable as OCI artifacts to GHCR.

## Charts

| Chart | Description |
|-------|-------------|
| [sonarr](sonarr/) | PVR for Usenet and BitTorrent |
| [radarr](radarr/) | Movie collection manager |
| [lidarr](lidarr/) | Music collection manager |
| [readarr](readarr/) | E-book and audiobook manager |
| [prowlarr](prowlarr/) | Indexer manager |
| [whisparr](whisparr/) | Adult media manager |

## Database Modes

Each chart supports four database backends:

- **sqlite** (default): Local SQLite in `/config`
- **postgresExternal**: Connect to an existing PostgreSQL instance
- **cnpgExisting**: Connect to an existing CloudNativePG cluster/pooler
- **postgresBitnami**: Install Bitnami PostgreSQL as a subchart

## Publishing

Charts are published to `oci://ghcr.io/vidurb/charts` when tags matching `charts-v*` or `v*` are pushed:

```bash
git tag charts-v0.1.0
git push origin charts-v0.1.0
```

## Installation

```bash
helm install sonarr oci://ghcr.io/vidurb/charts/sonarr
```

Add the OCI registry if needed:

```bash
helm registry login ghcr.io
```
