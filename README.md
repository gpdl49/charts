# Homestacks Helm Charts

Standalone Helm charts for the media stack, publishable as OCI artifacts to GHCR.

## Charts

| Chart | Description |
|-------|-------------|
| [sonarr](sonarr/) | PVR for Usenet and BitTorrent |
| [radarr](radarr/) | Movie collection manager |
| [lidarr](lidarr/) | Music collection manager |
| [prowlarr](prowlarr/) | Indexer manager |
| [navidrome](navidrome/) | Music server (Subsonic and Jellyfin APIs), optional oauth2-proxy sidecar |
| [droppedneedle](droppedneedle/) | Music requests and downloads, settings seeded into its `config.json` |
| [seerr](seerr/) | Media requests (Plex), settings and secrets merged into its `settings.json` |

## Database Modes

Each Servarr chart supports four database backends:

- **sqlite** (default): Local SQLite in `/config`
- **postgresExternal**: Connect to an existing PostgreSQL instance
- **cnpgExisting**: Connect to an existing CloudNativePG cluster/pooler
- **postgresBitnami**: Install Bitnami PostgreSQL as a subchart

## Publishing

Charts are published to `oci://ghcr.io/gpdl49/charts` when a `charts-v*` tag is
pushed. Each chart is pushed at its `Chart.yaml` version, and only if that version
does not exist yet: a published version is never overwritten, because the
clusters pin exact versions (`ref.tag` in their `OCIRepository`).

To ship a chart change:

1. Bump `version:` in the chart's `Chart.yaml`.
2. In the same commit, update `ref.tag` in every `OCIRepository` that uses it
   (`apps/media/servarr-shared/`, `clusters/centerpoint/media-system/`).
3. Tag and push:

```bash
git tag charts-v0.1.10
git push origin charts-v0.1.10
```

Flux fails to fetch the new tag until the publish run finishes, then rolls it out.

## Installation

The packages are private, so log in first (a GitHub token with `read:packages`):

```bash
helm registry login ghcr.io
helm install sonarr oci://ghcr.io/gpdl49/charts/sonarr
```

In the clusters, Flux pulls them through `OCIRepository`/`HelmRelease` objects with a GHCR pull secret.

`ghcr.io/gpdl49/charts/nzbfast`, also used by the clusters, is not built from this directory.
