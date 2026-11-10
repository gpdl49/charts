# servarr-common

Library chart holding the templates every Servarr app chart (`sonarr`, `radarr`,
`lidarr`, `prowlarr`) renders: StatefulSet, config PVC, Service, Ingress and
the CloudNativePG `Database` objects, plus their helpers. It renders nothing on
its own and is not published: each app chart vendors it through a
`file://../servarr-common` dependency, so the packaged app chart is
self-contained.

## Using it

An app chart is `Chart.yaml`, `values.yaml`, `values.schema.json` and one
single-line template per resource:

```yaml
# charts/<app>/templates/statefulset.yaml
{{- include "servarr-common.statefulset" . }}
```

Available templates: `servarr-common.statefulset`, `servarr-common.service`,
`servarr-common.pvc`, `servarr-common.ingress`, `servarr-common.cnpgDatabase`.

The app chart's `name` must be the app's name: it is the prefix of the
`<APP>__SECTION__KEY` environment variables the app reads its config from
(`sonarr` → `SONARR__AUTH__APIKEY`). The values contract is the one in
[`../sonarr/values.yaml`](../sonarr/values.yaml); every app chart carries the full
set, since a library chart cannot supply its parent's defaults.

## Changing it

A change here changes every app chart that uses it. Bump this chart's
`version`, run `helm dependency update` in each app chart (refreshes its
`Chart.lock`), and bump each app chart's `version` too. CI fails a pull request
that changes a chart without bumping its version.
