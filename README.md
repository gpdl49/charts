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
| [servarr-common](servarr-common/) | Library chart: the Servarr charts' shared templates (not published) |

## Servarr charts and `servarr-common`

The four Servarr charts are thin: `Chart.yaml`, `values.yaml`,
`values.schema.json` and one single-line template per resource. The templates
live in the [servarr-common](servarr-common/) library chart, which each app
chart vendors through a `file://../servarr-common` dependency (it is not
published on its own). A Servarr chart for another app (Readarr, Whisparr, ...)
is a copy of `sonarr/` with its name, port and image changed.

Each Servarr chart supports four database backends:

- **sqlite** (default): Local SQLite in `/config`
- **postgresExternal**: Connect to an existing PostgreSQL instance
- **cnpgExisting**: Connect to an existing CloudNativePG cluster/pooler
- **postgresBitnami**: Install Bitnami PostgreSQL as a subchart

## CI

[`scripts/ci/helm-charts.sh`](../scripts/ci/helm-charts.sh) does all of it, for
every `charts/*/Chart.yaml` (no chart list to keep in sync):

- `check`: `helm dependency build` (fails when a `Chart.lock` is stale),
  `helm lint` and `helm template` once per `charts/<chart>/ci/*-values.yaml`,
  or with the defaults when a chart has none. The Servarr charts' `ci/` is a
  symlink to [`servarr-common/ci/`](servarr-common/ci/).
- `version-check <ref>`: fails when a chart changed since `<ref>` (docs and
  `ci/` aside) without a `version:` bump.
- `publish`: pushes each chart version the registry does not have yet.
- `check-and-publish`: validates charts and publishes using the same built
  dependencies. Dependency downloads are retried up to four times with backoff.

Pull requests run `check` and `version-check` (`helm-charts-pr.yaml`). Run them
locally with `scripts/ci/helm-charts.sh check` and
`scripts/ci/helm-charts.sh version-check origin/main`.

## Publishing

Charts are published to `oci://ghcr.io/gpdl49/charts` by
`publish-helm-charts.yaml` on every push to `main` that touches `charts/` (and on
manual dispatch). Each chart is pushed at its `Chart.yaml` version, and only if
the registry answers that the version does not exist: a published version is
never overwritten, because the clusters pin exact versions (`ref.tag` in their
`OCIRepository`). If the registry lookup fails for any other reason the chart is
not pushed and the run fails; re-run it.

To ship a chart change:

1. Bump `version:` in the chart's `Chart.yaml`. Changing `servarr-common` means
   bumping it, updating its `version` in each Servarr chart's `dependencies`,
   running `helm dependency update charts/<app>`, and bumping each app chart.
   Renovate's image bumps in `charts/*/values.yaml` cannot bump `Chart.yaml`:
   bump it on the Renovate branch before merging.
2. In the same commit, update `ref.tag` in every `OCIRepository` that uses it
   (`apps/media/servarr-shared/`, `clusters/centerpoint/media-system/`).
3. Merge. Flux fails to fetch the new tag for the few minutes until the publish
   run finishes, then rolls it out.

## Installation

The packages are private, so log in first (a GitHub token with `read:packages`):

```bash
helm registry login ghcr.io
helm install sonarr oci://ghcr.io/gpdl49/charts/sonarr
```

In the clusters, Flux pulls them through `OCIRepository`/`HelmRelease` objects with a GHCR pull secret.

`ghcr.io/gpdl49/charts/nzbfast`, also used by the clusters, is not built from this directory.
