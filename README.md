# Homestacks Helm Charts

Standalone Helm charts for the media stack, publishable as OCI artifacts to GHCR.

## Charts

| Chart | Description |
|-------|-------------|
| [sonarr](sonarr/) | PVR for Usenet and BitTorrent |
| [radarr](radarr/) | Movie collection manager |
| [lidarr](lidarr/) | Music collection manager |
| [readarr](readarr/) | E-book and audiobook manager — **unused**: Readarr runs as a plain StatefulSet in `clusters/centerpoint/media-system/readarr/` |
| [prowlarr](prowlarr/) | Indexer manager |
| [whisparr](whisparr/) | Adult media manager |
| [navidrome](navidrome/) | Music server (Subsonic and Jellyfin APIs), optional oauth2-proxy sidecar |
| [droppedneedle](droppedneedle/) | Music requests and downloads, settings seeded into its `config.json` |

## Database Modes

Each Servarr chart supports four database backends:

- **sqlite** (default): Local SQLite in `/config`
- **postgresExternal**: Connect to an existing PostgreSQL instance
- **cnpgExisting**: Connect to an existing CloudNativePG cluster/pooler
- **postgresBitnami**: Install Bitnami PostgreSQL as a subchart

## Publishing

Charts are published to `oci://ghcr.io/gpdl49/charts` when tags matching `charts-v*` or `v*` are pushed:

```bash
git tag charts-v0.1.0
git push origin charts-v0.1.0
```

## Installation

The packages are private, so log in first (a GitHub token with `read:packages`):

```bash
helm registry login ghcr.io
helm install sonarr oci://ghcr.io/gpdl49/charts/sonarr
```

In the clusters, Flux pulls them through `OCIRepository`/`HelmRelease` objects with a GHCR pull secret.

`ghcr.io/gpdl49/charts/nzbfast`, also used by the clusters, is not built from this directory.
