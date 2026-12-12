# Helm charts

Standalone Helm charts for a self-hosted media stack, published as OCI
artifacts to `oci://ghcr.io/gpdl49/charts`. They were split out of the
`charts/` directory of `gpdl49/homestacks`, which now includes this repository
as a submodule.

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
published on its own). A Servarr chart for another app (Readarr, ...)
is a copy of `sonarr/` with its name, port and image changed.

Each Servarr chart supports four database backends:

- **sqlite** (default): Local SQLite in `/config`
- **postgresExternal**: Connect to an existing PostgreSQL instance
- **cnpgExisting**: Connect to an existing CloudNativePG cluster/pooler
- **postgresBitnami**: Install Bitnami PostgreSQL as a subchart

## CI

[`scripts/helm-charts.sh`](scripts/helm-charts.sh) does all of it, for every
`*/Chart.yaml` at the repository root (no chart list to keep in sync):

- `check`: `helm dependency build` (fails when a `Chart.lock` is stale),
  `helm lint` and `helm template` once per `<chart>/ci/*-values.yaml`,
  or with the defaults when a chart has none. The Servarr charts' `ci/` is a
  symlink to [`servarr-common/ci/`](servarr-common/ci/).
- `version-check <ref>`: fails when a chart changed since `<ref>` (docs and
  `ci/` aside) without a `version:` bump.
- `publish`: pushes each chart version the registry does not have yet.
- `check-and-publish`: validates charts and publishes using the same built
  dependencies. Dependency downloads are retried up to four times with backoff.

Pull requests run `check` and `version-check`
([`helm-charts-pr.yaml`](.github/workflows/helm-charts-pr.yaml)) on
GitHub-hosted runners. Run them locally with `scripts/helm-charts.sh check`
and `scripts/helm-charts.sh version-check origin/main`.

## Publishing

Charts are published to `oci://ghcr.io/gpdl49/charts/<name>` by
[`publish-helm-charts.yaml`](.github/workflows/publish-helm-charts.yaml) on
every push to `main` (and on manual dispatch), with the workflow's
`GITHUB_TOKEN`. Each chart is pushed at its `Chart.yaml` version, and only if
the registry answers that the version does not exist: a published version is
never overwritten, because consumers pin exact versions (for Flux, `ref.tag`
in an `OCIRepository`). If the registry lookup fails for any other reason the
chart is not pushed and the run fails; re-run it.

The GHCR packages predate this repository (they were first published from
`gpdl49/homestacks`), so `GITHUB_TOKEN` can only push to a package after this
repository is given **Write** under that package's *Package settings → Manage
Actions access*. Until then the publish run fails. A brand-new chart's package
is created by its first push and is linked to this repository automatically.

To ship a chart change:

1. Bump `version:` in the chart's `Chart.yaml`. Changing `servarr-common` means
   bumping it, updating its `version` in each Servarr chart's `dependencies`,
   running `helm dependency update <app>`, and bumping each app chart.
   Renovate's image bumps in `*/values.yaml` cannot bump `Chart.yaml`: bump it
   on the Renovate branch before merging.
2. Merge. The publish run pushes the new version a few minutes later.
3. Move the consumers' pins (in homestacks, the `OCIRepository` `ref.tag`s in
   `apps/media/servarr-shared/` and `clusters/centerpoint/media-system/`, and
   the `charts` submodule pointer).

## Installation

The packages are public, so no registry login is needed:

```bash
helm install sonarr oci://ghcr.io/gpdl49/charts/sonarr --version 0.3.4
```

`ghcr.io/gpdl49/charts/nzbfast` is not built from this repository.

## License

[MIT](LICENSE).
