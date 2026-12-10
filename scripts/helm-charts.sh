#!/usr/bin/env bash
# Lint, render, version-check and publish the charts in this repository.
#
# The chart list is every */Chart.yaml at the repository root; nothing here
# names a chart.
# Library charts (`type: library`) are linted and vendored into the charts that
# depend on them, never rendered or published on their own.
#
#   helm-charts.sh list                  application charts, one per line
#   helm-charts.sh check                 dependency build, lint and template
#   helm-charts.sh version-check <ref>   charts changed since <ref> bumped their version
#   helm-charts.sh publish               push every version not yet in the registry
#   helm-charts.sh check-and-publish     validate and publish the same dependencies
#
# `check` renders a chart once per <chart>/ci/*-values.yaml file (the
# chart-testing layout), or once with its defaults when it has none.
#
# `publish` needs GHCR_USER and GHCR_TOKEN (packages: write) in the
# environment, and takes OCI_REPO (default ghcr.io/gpdl49/charts).
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

OCI_REPO=${OCI_REPO:-ghcr.io/gpdl49/charts}

chart_field() { # <chart dir> <key>: a top-level scalar from Chart.yaml
  awk -v k="$2:" '$1 == k { gsub(/"/, "", $2); print $2; exit }' "$1/Chart.yaml"
}

is_library() { [ "$(chart_field "$1" type)" = library ]; }

retry() {
  local attempt delay=2
  for attempt in 1 2 3 4; do
    if "$@"; then return 0; fi
    if [ "$attempt" -eq 4 ]; then
      echo "::error::Command failed after $attempt attempts: $*" >&2
      return 1
    fi
    echo "::warning::Command failed (attempt $attempt/4); retrying in ${delay}s: $*" >&2
    sleep "$delay"
    delay=$((delay * 2))
  done
}

all_charts() {
  for f in */Chart.yaml; do dirname "$f"; done
}

app_charts() {
  for c in $(all_charts); do is_library "$c" || echo "$c"; done
}

add_repos() {
  # `helm dependency build` resolves http(s) dependencies only through added
  # repos; add each distinct one under a stable name.
  grep -ho 'repository: *"\?https://[^"]*' */Chart.yaml 2>/dev/null |
    sed 's/repository: *"\{0,1\}//' | sort -u | while read -r url; do
    retry helm repo add "dep-$(printf '%s' "$url" | cksum | cut -d' ' -f1)" "$url" --force-update >/dev/null || return 1
  done
}

build_deps() {
  add_repos
  for c in $(all_charts); do
    if grep -q '^dependencies:' "$c/Chart.yaml"; then
      # build, not update: fails when Chart.lock is out of date with Chart.yaml.
      retry helm dependency build "$c" --skip-refresh
    fi
  done
}

cmd_check() {
  build_deps
  local failed=0
  for c in $(all_charts); do
    if is_library "$c"; then
      echo "::group::lint $c (library)"
      helm lint "$c" || failed=1
      echo "::endgroup::"
      continue
    fi
    local values=("$c"/ci/*-values.yaml)
    [ -e "${values[0]}" ] || values=("")
    for v in "${values[@]}"; do
      local args=() label="defaults"
      if [ -n "$v" ]; then args=(-f "$v"); label=$(basename "$v"); fi
      echo "::group::$c ($label)"
      if ! helm lint "$c" ${args[@]+"${args[@]}"} ||
        ! helm template test "$c" --namespace default ${args[@]+"${args[@]}"} >/dev/null; then
        echo "::error file=$c/Chart.yaml::$c fails to lint or render with $label"
        failed=1
      fi
      echo "::endgroup::"
    done
  done
  return "$failed"
}

cmd_version_check() {
  local base failed=0
  # Against the merge base, so commits that landed on the base branch since
  # this branch forked are not counted as this branch's changes.
  base=$(git merge-base "${1:?usage: version-check <base ref>}" HEAD)
  for c in $(all_charts); do
    git cat-file -e "$base:$c/Chart.yaml" 2>/dev/null || continue # new chart
    # Docs and CI fixtures do not ship in the rendered output.
    if git diff --quiet "$base" HEAD -- "$c" ":(exclude)$c/*.md" ":(exclude)$c/ci"; then
      continue
    fi
    local old new
    old=$(git show "$base:$c/Chart.yaml" | awk '$1 == "version:" { gsub(/"/, "", $2); print $2; exit }')
    new=$(chart_field "$c" version)
    if [ "$old" = "$new" ]; then
      echo "::error file=$c/Chart.yaml::$c changed but its version is still $new. Bump version: in $c/Chart.yaml (published versions are immutable)."
      failed=1
    else
      echo "$c: $old -> $new"
    fi
  done
  return "$failed"
}

registry_token() { # <repository path>: a pull token for one GHCR repository
  curl -fsS -u "$GHCR_USER:$GHCR_TOKEN" \
    "https://${OCI_REPO%%/*}/token?service=${OCI_REPO%%/*}&scope=repository:$1:pull" |
    sed -n 's/.*"token":"\([^"]*\)".*/\1/p'
}

published() { # <chart> <version>: exit 0 published, 1 definitely not, 2 unknown
  local host=${OCI_REPO%%/*} path="${OCI_REPO#*/}/$1" token code
  token=$(registry_token "$path") || return 2
  [ -n "$token" ] || return 2
  code=$(curl -sS -o /dev/null -w '%{http_code}' -I \
    -H "Authorization: Bearer $token" \
    -H 'Accept: application/vnd.oci.image.manifest.v1+json, application/vnd.oci.image.index.v1+json' \
    "https://$host/v2/$path/manifests/$2") || return 2
  case "$code" in
    200) return 0 ;;
    404) return 1 ;; # unknown tag, or a package that does not exist yet
    *) echo "::warning::$OCI_REPO/$1:$2 lookup returned HTTP $code" >&2; return 2 ;;
  esac
}

cmd_publish() {
  : "${GHCR_USER:?}" "${GHCR_TOKEN:?}"
  printf '%s' "$GHCR_TOKEN" | helm registry login "${OCI_REPO%%/*}" -u "$GHCR_USER" --password-stdin
  if [ "${1:-}" != "--deps-built" ]; then build_deps; fi
  local out failed=0 server_url=${GITHUB_SERVER_URL:-https://github.com} repo=${GITHUB_REPOSITORY:-gpdl49/charts}
  out=$(mktemp -d)
  for c in $(app_charts); do
    local name version rc=0
    name=$(chart_field "$c" name)
    version=$(chart_field "$c" version)
    # A published version is immutable: clusters pin exact versions, so a
    # re-push would change what they run without a Git change. Only a definite
    # "not found" publishes; a registry error fails the run instead.
    published "$name" "$version" || rc=$?
    case "$rc" in
      0) echo "$name $version is already published; skipping"; continue ;;
      1) ;;
      *) echo "::error::cannot tell whether $name $version is published; not pushing it"; failed=1; continue ;;
    esac
    if ! grep -q '^annotations:' "$c/Chart.yaml"; then
      printf '%s\n' \
        "annotations:" \
        "  org.opencontainers.image.source: $server_url/$repo" \
        "  org.opencontainers.image.url: $server_url/$repo/tree/main/$c" \
        "  org.opencontainers.image.documentation: $server_url/$repo/blob/main/$c/README.md" \
        >>"$c/Chart.yaml"
    fi
    helm package "$c" --destination "$out"
    helm push "$out/$name-$version.tgz" "oci://$OCI_REPO"
    echo "::notice::published $OCI_REPO/$name:$version"
  done
  return "$failed"
}

case "${1:-}" in
  list) app_charts ;;
  check) cmd_check ;;
  version-check) shift; cmd_version_check "$@" ;;
  publish) cmd_publish ;;
  check-and-publish) cmd_check; cmd_publish --deps-built ;;
  *) sed -n '2,19p' "$0" >&2; exit 64 ;;
esac
