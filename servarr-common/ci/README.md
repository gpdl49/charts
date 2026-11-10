# Servarr CI values

Each `*-values.yaml` here is one `helm lint` + `helm template` run of every
Servarr app chart (their `ci/` is a symlink to this directory), driven by
[`scripts/ci/helm-charts.sh`](../../../scripts/ci/helm-charts.sh) `check`.
Together they cover the four database modes and every optional block.
